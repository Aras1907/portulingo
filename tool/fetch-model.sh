#!/bin/sh
# Downloads the Portuguese speech model that Android builds bundle (too large for git). Run once before building.
# Kroko-ASR community model (CC BY-SA, https://huggingface.co/Banafo/Kroko-ASR) in sherpa-onnx form.
set -eu
dir="$(dirname "$0")/../assets/speech"
base=https://huggingface.co/kouhxp/sherpa-onnx-streaming-zipformer-pt-kroko/resolve/d0472d0660a2f6040132e42da37d6906368bcbb7
mkdir -p "$dir"
cd "$dir"
for f in encoder.onnx decoder.onnx joiner.onnx tokens.txt; do
  [ -f "$f" ] || { curl -fL -o "$f.part" "$base/$f" && mv "$f.part" "$f"; }
done
sha256sum -c <<SUMS
336b9a62fd37d8b94855fcbe0414000aa5f1bd75d4cb907e112bd6b7ef97c52e  encoder.onnx
2380832dbb1867779a550aea3948776d6a53ffa1cccd075bb7592ebaf21b7638  decoder.onnx
de7afbc23e7e55af7fed85780690b8f883c62b881fe14d546d9677151581962f  joiner.onnx
ff7e774b59714285d211a524223885fd9884cb878af97635d10042f56dbc56cd  tokens.txt
SUMS
