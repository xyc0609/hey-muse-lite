#!/bin/bash
# Fetch existing project dependencies only. Nothing is installed globally.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cache=${HEYMUSE_DEPENDENCY_CACHE:-"$root/.release-cache"}
mkdir -p "$cache" "$root/Vendor/static" "$root/Resources/WakeModel"
scratch=$(mktemp -d /private/tmp/heymuse-dependencies.XXXXXX)
trap 'rm -rf "$scratch"' EXIT

download() {
  local name=$1 expected=$2 url=$3
  if test ! -f "$cache/$name"; then
    curl --fail --location --proto '=https' --tlsv1.2 --retry 2 --connect-timeout 20 "$url" -o "$cache/$name.partial"
    mv "$cache/$name.partial" "$cache/$name"
  fi
  local actual
  actual=$(shasum -a 256 "$cache/$name" | awk '{print $1}')
  if test "$actual" != "$expected"; then
    printf 'Checksum mismatch: %s\n' "$name" >&2
    exit 1
  fi
}
runtime=sherpa-onnx-v2.0.3-osx-arm64-static-no-tts-lib
model=sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01
download "$runtime.tar.bz2" 02d0059b66a8fcd20d711962943b37b59b499536077e6c3a42bb64c3d750455f "https://github.com/k2-fsa/sherpa-onnx/releases/download/v2.0.3/$runtime.tar.bz2"
download "$model.tar.bz2" f170013b4716e41b62b9bfd809687c207cef798ef9bc6534d524e17af9b6561a "https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/$model.tar.bz2"
tar -xjf "$cache/$runtime.tar.bz2" -C "$scratch"
tar -xjf "$cache/$model.tar.bz2" -C "$scratch"
for library in sherpa-onnx-c-api sherpa-onnx-core kaldi-decoder-core kaldi-hmm-gmm-core kaldi-native-fbank-core kaldi-native-io-core kissfft-float sherpa-onnx-kaldifst-core sherpa-onnx-fstfar sherpa-onnx-fst ssentencepiece_core utf8proc onnxruntime; do
  cp "$scratch/$runtime/lib/lib$library.a" "$root/Vendor/static/"
done
for component in encoder decoder joiner; do
  cp "$scratch/$model/$component-epoch-12-avg-2-chunk-16-left-64.int8.onnx" "$root/Resources/WakeModel/"
done
cp "$scratch/$model/tokens.txt" "$root/Resources/WakeModel/"
printf 'Pinned ARM64 runtime and INT8 model are ready.\n'
