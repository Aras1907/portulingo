#!/bin/sh
# Downloads the Whisper base model that Android builds bundle (too large for git). Run once before building.
set -eu
dir="$(dirname "$0")/../assets/whisper"
base=https://huggingface.co/csukuangfj/sherpa-onnx-whisper-base/resolve/bb53ee204431c90d314c1cc08d28d23e5b7927cc
mkdir -p "$dir"
cd "$dir"
for f in base-encoder.int8.onnx base-decoder.int8.onnx base-tokens.txt; do
  [ -f "$f" ] || { curl -fL -o "$f.part" "$base/$f" && mv "$f.part" "$f"; }
done
sha256sum -c <<SUMS
0b8fb1304b6109976038efff5ace81720e00386f3ff6b54ee8c75291ca0a1e11  base-encoder.int8.onnx
9759d217388a01b3a4c7c15533201067b48ae819c4daafc8624e64b9409dc02d  base-decoder.int8.onnx
SUMS
