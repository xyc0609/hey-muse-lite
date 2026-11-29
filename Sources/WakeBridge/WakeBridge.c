#include "WakeBridge.h"
#include "sherpa-onnx/c-api/c-api.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
struct HMWake { const SherpaOnnxKeywordSpotter *model; const SherpaOnnxOnlineStream *stream; };
HMWake *hm_wake_create(const char *root, float sensitivity) {
  if (!root || sensitivity < 0 || sensitivity > 1) return NULL;
  char paths[5][4096];
  const char *names[] = {"encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx",
    "decoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx",
    "joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx", "tokens.txt", "keywords.txt"};
  for (int i=0;i<5;i++) if (snprintf(paths[i],4096,"%s/%s",root,names[i]) >= 4096) return NULL;
  SherpaOnnxKeywordSpotterConfig c = {0};
  c.feat_config.sample_rate=16000; c.feat_config.feature_dim=80;
  c.model_config.transducer.encoder=paths[0]; c.model_config.transducer.decoder=paths[1];
  c.model_config.transducer.joiner=paths[2]; c.model_config.tokens=paths[3];
  c.model_config.num_threads=1; c.model_config.provider="cpu";
  c.max_active_paths=4; c.num_trailing_blanks=1;
  c.keywords_score=1.0f+sensitivity; c.keywords_threshold=0.45f-0.4f*sensitivity;
  c.keywords_file=paths[4];
  HMWake *w=calloc(1,sizeof *w); if(!w) return NULL;
  w->model=SherpaOnnxCreateKeywordSpotter(&c);
  if(w->model) w->stream=SherpaOnnxCreateKeywordStream(w->model);
  if(!w->model || !w->stream) { hm_wake_destroy(w); return NULL; }
  return w;
}
int32_t hm_wake_accept(HMWake *w,const float *samples,int32_t n) {
  if(!w || !samples || n<=0 || n>16000) return -1;
  SherpaOnnxOnlineStreamAcceptWaveform(w->stream,16000,samples,n);
  int found=0;
  while(SherpaOnnxIsKeywordStreamReady(w->model,w->stream)) {
    SherpaOnnxDecodeKeywordStream(w->model,w->stream);
    const SherpaOnnxKeywordResult *r=SherpaOnnxGetKeywordResult(w->model,w->stream);
    if(r && r->keyword && !strcmp(r->keyword,"HEY_MUSE")) found=1;
    SherpaOnnxDestroyKeywordResult(r);
    if(found) { SherpaOnnxResetKeywordStream(w->model,w->stream); break; }
  }
  return found;
}
void hm_wake_destroy(HMWake *w) {
  if(!w) return;
  if(w->stream) SherpaOnnxDestroyOnlineStream(w->stream);
  if(w->model) SherpaOnnxDestroyKeywordSpotter(w->model);
  free(w);
}
