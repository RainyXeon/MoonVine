#ifndef VFFMPEG_HELPERS_H
#define VFFMPEG_HELPERS_H

#include <libavutil/channel_layout.h>
#include <libavutil/frame.h>

static inline void vff_frame_setup_audio(
    AVFrame *frame,
    int nb_samples,
    int sample_rate,
    enum AVSampleFormat format,
    int nb_channels
) {
  frame->nb_samples = nb_samples;
  frame->sample_rate = sample_rate;
  frame->format = format;
  av_channel_layout_default(&frame->ch_layout, nb_channels);
}

static inline int vff_frame_alloc_audio(
    AVFrame *frame,
    int nb_samples,
    int sample_rate,
    enum AVSampleFormat format,
    int nb_channels
) {
  if (!frame) return AVERROR(EINVAL);

  frame->nb_samples = nb_samples;
  frame->sample_rate = sample_rate;
  frame->format = format;

  av_channel_layout_uninit(&frame->ch_layout);
  av_channel_layout_default(&frame->ch_layout, nb_channels);

  return av_frame_get_buffer(frame, 0);
}

static inline uint8_t *vff_frame_data(const AVFrame *frame, int plane) {
  return frame->data[plane];
}

static inline int vff_frame_linesize(const AVFrame *frame, int plane) {
  return frame->linesize[plane];
}

static inline int vff_frame_nb_samples(const AVFrame *frame) {
  return frame->nb_samples;
}

static inline int vff_frame_sample_rate(const AVFrame *frame) {
  return frame->sample_rate;
}

static inline int vff_frame_channels(const AVFrame *frame) {
  return frame->ch_layout.nb_channels;
}

static inline int64_t vff_frame_pts(const AVFrame *frame) {
  return frame->pts;
}

static inline void vff_frame_set_pts(AVFrame *frame, int64_t pts) {
  frame->pts = pts;
}

#if defined(__linux__)
// Stubs for unused hwcontext_vaapi / hwcontext_drm / X11 symbols compiled into upstream linux_x86_64/arm64 libavutil.a
#define VFF_WEAK_STUB(name) __attribute__((weak)) int name(void) { return -1; }
VFF_WEAK_STUB(drmGetVersion)
VFF_WEAK_STUB(drmFreeVersion)
VFF_WEAK_STUB(drmGetNodeTypeFromFd)
VFF_WEAK_STUB(drmGetRenderDeviceNameFromFd)
VFF_WEAK_STUB(drmGetDevice)
VFF_WEAK_STUB(drmFreeDevice)
VFF_WEAK_STUB(vaExportSurfaceHandle)
VFF_WEAK_STUB(vaErrorStr)
VFF_WEAK_STUB(vaSyncSurface)
VFF_WEAK_STUB(vaReleaseBufferHandle)
VFF_WEAK_STUB(vaDestroyImage)
VFF_WEAK_STUB(vaUnmapBuffer)
VFF_WEAK_STUB(vaPutImage)
VFF_WEAK_STUB(vaDestroySurfaces)
VFF_WEAK_STUB(vaCreateSurfaces)
VFF_WEAK_STUB(vaQuerySurfaceAttributes)
VFF_WEAK_STUB(vaMaxNumImageFormats)
VFF_WEAK_STUB(vaQueryImageFormats)
VFF_WEAK_STUB(vaQueryVendorString)
VFF_WEAK_STUB(vaTerminate)
VFF_WEAK_STUB(vaSetErrorCallback)
VFF_WEAK_STUB(vaSetInfoCallback)
VFF_WEAK_STUB(vaInitialize)
VFF_WEAK_STUB(vaGetDisplayDRM)
VFF_WEAK_STUB(vaSetDriverName)
VFF_WEAK_STUB(vaGetDisplay)
VFF_WEAK_STUB(vaCreateImage)
VFF_WEAK_STUB(vaMapBuffer2)
VFF_WEAK_STUB(vaDeriveImage)
VFF_WEAK_STUB(vaGetImage)
VFF_WEAK_STUB(vaAcquireBufferHandle)
VFF_WEAK_STUB(vaGetDisplayAttributes)
VFF_WEAK_STUB(XCloseDisplay)
VFF_WEAK_STUB(XOpenDisplay)
VFF_WEAK_STUB(XDisplayName)
#undef VFF_WEAK_STUB
#endif

#endif
