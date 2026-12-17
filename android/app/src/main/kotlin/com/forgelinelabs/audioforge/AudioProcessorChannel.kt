package com.forgelinelabs.audioforge

import android.content.ContentValues
import android.content.Context
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.media.MediaMuxer
import android.os.Build
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream

class AudioProcessorChannel(private val context: Context) {

    companion object {
        const val CHANNEL_NAME = "com.forgelinelabs.audioforge/audio_processor"
        private const val CODEC_TIMEOUT_US = 10_000L
    }

    private val scope = CoroutineScope(Dispatchers.Default + SupervisorJob())

    fun setup(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDuration" -> {
                    val path = call.argument<String>("path") ?: ""
                    scope.launch {
                        val ms = getDurationMs(path)
                        withContext(Dispatchers.Main) { result.success(ms) }
                    }
                }
                "processAudio" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as Map<String, Any?>
                    scope.launch {
                        try {
                            val out = processAudio(args)
                            withContext(Dispatchers.Main) { result.success(out) }
                        } catch (e: Exception) {
                            withContext(Dispatchers.Main) {
                                result.error("PROCESS_ERROR", e.message ?: "Unknown error", null)
                            }
                        }
                    }
                }
                "saveToMusic" -> {
                    val path = call.argument<String>("path") ?: ""
                    val displayName = call.argument<String>("displayName") ?: "audio.m4a"
                    scope.launch {
                        try {
                            val uri = saveToMediaStore(path, displayName)
                            withContext(Dispatchers.Main) { result.success(uri) }
                        } catch (e: Exception) {
                            withContext(Dispatchers.Main) {
                                result.error("SAVE_ERROR", e.message ?: "Save failed", null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getDurationMs(path: String): Long {
        val mmr = MediaMetadataRetriever()
        return try {
            mmr.setDataSource(path)
            mmr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLong() ?: 0L
        } catch (e: Exception) {
            0L
        } finally {
            mmr.release()
        }
    }

    private data class PcmData(
        val bytes: ByteArray,
        val sampleRate: Int,
        val channelCount: Int,
    )

    private suspend fun processAudio(args: Map<String, Any?>): Map<String, Any?> {
        val sourcePath = args["sourcePath"] as String
        val outputPath = args["outputPath"] as String
        val operation  = args["operation"] as String
        val bitrateKbps = (args["bitrateKbps"] as? Int) ?: 128

        val startMs = if (operation == "trim") (args["trimStartMs"] as? Long) ?: 0L else 0L
        val endMs   = if (operation == "trim") (args["trimEndMs"]   as? Long) ?: Long.MAX_VALUE else Long.MAX_VALUE
        val speed   = if (operation == "speed") (args["speedFactor"] as? Double) ?: 1.0 else 1.0

        File(outputPath).parentFile?.mkdirs()
        val sourceFile = File(sourcePath)

        val pcm = decodeAudioToPcm(sourcePath, startMs, endMs)
        val finalPcm = if (speed != 1.0) scalePcmSpeed(pcm, speed) else pcm
        encodePcmToAac(finalPcm, outputPath, bitrateKbps)

        return mapOf(
            "success" to true,
            "sourceSizeBytes" to sourceFile.length(),
            "outputSizeBytes" to File(outputPath).length(),
        )
    }

    private suspend fun decodeAudioToPcm(
        sourcePath: String,
        startMs: Long,
        endMs: Long,
    ): PcmData = withContext(Dispatchers.IO) {
        val extractor = MediaExtractor()
        extractor.setDataSource(sourcePath)

        var audioTrack = -1
        var inputFormat: MediaFormat? = null
        for (i in 0 until extractor.trackCount) {
            val fmt = extractor.getTrackFormat(i)
            if (fmt.getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true) {
                audioTrack = i
                inputFormat = fmt
                break
            }
        }
        require(audioTrack >= 0) { "No audio track in $sourcePath" }
        extractor.selectTrack(audioTrack)

        if (startMs > 0) {
            extractor.seekTo(startMs * 1000L, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
        }

        val mime = inputFormat!!.getString(MediaFormat.KEY_MIME)!!
        val sampleRate  = inputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        val channelCount = inputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val endUs = if (endMs == Long.MAX_VALUE) Long.MAX_VALUE else endMs * 1000L

        val decoder = MediaCodec.createDecoderByType(mime)
        decoder.configure(inputFormat, null, null, 0)
        decoder.start()

        val pcmOut = ByteArrayOutputStream()
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var outputDone = false

        try {
            while (!outputDone && isActive) {
                if (!inputDone) {
                    val inIdx = decoder.dequeueInputBuffer(CODEC_TIMEOUT_US)
                    if (inIdx >= 0) {
                        val buf = decoder.getInputBuffer(inIdx)!!
                        val size = extractor.readSampleData(buf, 0)
                        val sampleTime = extractor.sampleTime
                        if (size < 0 || (endUs != Long.MAX_VALUE && sampleTime > endUs)) {
                            decoder.queueInputBuffer(inIdx, 0, 0, 0,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            decoder.queueInputBuffer(inIdx, 0, size, sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }
                val outIdx = decoder.dequeueOutputBuffer(info, CODEC_TIMEOUT_US)
                if (outIdx >= 0) {
                    if (info.size > 0) {
                        val buf = decoder.getOutputBuffer(outIdx)!!
                        val bytes = ByteArray(info.size)
                        buf.get(bytes)
                        pcmOut.write(bytes)
                    }
                    decoder.releaseOutputBuffer(outIdx, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                        outputDone = true
                    }
                }
            }
        } finally {
            decoder.stop()
            decoder.release()
            extractor.release()
        }

        PcmData(pcmOut.toByteArray(), sampleRate, channelCount)
    }

    private suspend fun saveToMediaStore(srcPath: String, displayName: String): String =
        withContext(Dispatchers.IO) {
            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Audio.Media.DISPLAY_NAME, displayName)
                put(MediaStore.Audio.Media.MIME_TYPE, "audio/mp4")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Audio.Media.RELATIVE_PATH, "Music/AudioForge")
                    put(MediaStore.Audio.Media.IS_PENDING, 1)
                }
            }
            val uri = resolver.insert(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values
            ) ?: throw Exception("MediaStore insert failed")

            resolver.openOutputStream(uri)?.use { out ->
                FileInputStream(srcPath).use { it.copyTo(out) }
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.Audio.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            }
            uri.toString()
        }

    // Linear interpolation resampling — changes pitch along with speed
    private fun scalePcmSpeed(pcm: PcmData, speedFactor: Double): PcmData {
        val bytesPerSample = 2
        val frameSize = pcm.channelCount * bytesPerSample
        val inputFrames = pcm.bytes.size / frameSize
        val outputFrames = (inputFrames / speedFactor).toInt()
        val output = ByteArray(outputFrames * frameSize)

        for (i in 0 until outputFrames) {
            val srcPos = i * speedFactor
            val srcIdx = srcPos.toInt()
            val frac = (srcPos - srcIdx).toFloat()
            val nextIdx = (srcIdx + 1).coerceAtMost(inputFrames - 1)

            for (ch in 0 until pcm.channelCount) {
                val o0 = (srcIdx * pcm.channelCount + ch) * bytesPerSample
                val o1 = (nextIdx * pcm.channelCount + ch) * bytesPerSample
                val s0 = (pcm.bytes[o0].toInt() and 0xFF) or (pcm.bytes[o0 + 1].toInt() shl 8)
                val s1 = (pcm.bytes[o1].toInt() and 0xFF) or (pcm.bytes[o1 + 1].toInt() shl 8)
                val interp = (s0 * (1 - frac) + s1 * frac).toInt()
                val outOff = (i * pcm.channelCount + ch) * bytesPerSample
                output[outOff]     = (interp and 0xFF).toByte()
                output[outOff + 1] = ((interp shr 8) and 0xFF).toByte()
            }
        }
        return pcm.copy(bytes = output)
    }

    private suspend fun encodePcmToAac(
        pcm: PcmData,
        outputPath: String,
        bitrateKbps: Int,
    ) = withContext(Dispatchers.IO) {
        val encoderFormat = MediaFormat.createAudioFormat(
            MediaFormat.MIMETYPE_AUDIO_AAC,
            pcm.sampleRate,
            pcm.channelCount,
        ).apply {
            setInteger(MediaFormat.KEY_BIT_RATE, bitrateKbps * 1000)
            setInteger(MediaFormat.KEY_AAC_PROFILE,
                MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 65536)
        }

        val encoder = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        encoder.configure(encoderFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        encoder.start()

        val muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var muxerTrack = -1
        var muxerStarted = false

        val info = MediaCodec.BufferInfo()
        var inputOffset = 0
        var inputDone = false
        var outputDone = false
        // AAC-LC: 1024 PCM samples per frame
        val pcmFrameBytes = 1024 * pcm.channelCount * 2
        var ptsUs = 0L
        val ptsDeltaUs = 1024L * 1_000_000L / pcm.sampleRate

        try {
            while (!outputDone && isActive) {
                if (!inputDone) {
                    val inIdx = encoder.dequeueInputBuffer(CODEC_TIMEOUT_US)
                    if (inIdx >= 0) {
                        val buf = encoder.getInputBuffer(inIdx)!!
                        buf.clear()
                        val remaining = pcm.bytes.size - inputOffset
                        if (remaining <= 0) {
                            encoder.queueInputBuffer(inIdx, 0, 0, ptsUs,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            val chunk = minOf(pcmFrameBytes, remaining)
                            buf.put(pcm.bytes, inputOffset, chunk)
                            encoder.queueInputBuffer(inIdx, 0, chunk, ptsUs, 0)
                            inputOffset += chunk
                            ptsUs += ptsDeltaUs
                        }
                    }
                }

                val outIdx = encoder.dequeueOutputBuffer(info, CODEC_TIMEOUT_US)
                when {
                    outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        muxerTrack = muxer.addTrack(encoder.outputFormat)
                        muxer.start()
                        muxerStarted = true
                    }
                    outIdx >= 0 -> {
                        val codecConfig = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                        if (muxerStarted && info.size > 0 && !codecConfig) {
                            muxer.writeSampleData(muxerTrack, encoder.getOutputBuffer(outIdx)!!, info)
                        }
                        encoder.releaseOutputBuffer(outIdx, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                            outputDone = true
                        }
                    }
                }
            }
        } finally {
            encoder.stop()
            encoder.release()
            if (muxerStarted) muxer.stop()
            muxer.release()
        }
    }
}
