#pragma once
#include <stdint.h>
typedef struct HMWake HMWake;
HMWake *hm_wake_create(const char *model_dir, float sensitivity);
int32_t hm_wake_accept(HMWake *wake, const float *samples, int32_t count);
void hm_wake_destroy(HMWake *wake);
