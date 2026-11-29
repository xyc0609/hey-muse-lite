# Third-party notices

Original HeyMuse Lite code is MIT. Dependencies retain their own licenses and notices; the executable is not wholly MIT-licensed. Full notices are included in Resources/ThirdParty and in the application's Resources/ThirdParty directory. No source changes were made to the redistributed upstream components.

| Component | Pinned source / version | License |
|---|---|---|
| sherpa-onnx | [v2.0.3](https://github.com/k2-fsa/sherpa-onnx/tree/v2.0.3) | Apache-2.0 |
| English GigaSpeech 3.3M KWS INT8 weights, tokens | [official model](https://github.com/k2-fsa/sherpa-onnx/releases/tag/kws-models), 2024-01-01 | Apache-2.0; model README and [publisher clarification](https://github.com/k2-fsa/sherpa-onnx/issues/3802) |
| ONNX Runtime | [1.28.2 packaged source/runtime](https://github.com/csukuangfj/onnxruntime-libs/releases/tag/v1.28.2) | MIT; additional bundled ThirdPartyNotices.txt |
| kaldi-decoder | [v0.4.0](https://github.com/k2-fsa/kaldi-decoder/tree/v0.4.0) | Apache-2.0 |
| kaldi-hmm-gmm | [v1.2.1](https://github.com/csukuangfj/kaldi-hmm-gmm/tree/v1.2.1) | Apache-2.0 |
| kaldi-native-fbank | [v1.23.1](https://github.com/csukuangfj/kaldi-native-fbank/tree/v1.23.1) | Apache-2.0 |
| kaldi-native-io | [v1.23.2](https://github.com/csukuangfj/kaldi_native_io/tree/v1.23.2) | Apache-2.0 |
| kaldifst | [v1.9.0](https://github.com/k2-fsa/kaldifst/tree/v1.9.0) | Apache-2.0 |
| OpenFST | [v1.8.5-2026-07-09](https://github.com/csukuangfj/openfst/tree/v1.8.5-2026-07-09) | Apache-2.0 |
| KissFFT | [febd4ca](https://github.com/mborgerding/kissfft/tree/febd4caeed32e33ad8b2e0bb5ea77542c40f18ec) | BSD-3-Clause |
| simple-sentencepiece | [v0.7](https://github.com/pkufool/simple-sentencepiece/tree/v0.7) | Apache-2.0 |
| utf8proc | [v2.12.0](https://github.com/JuliaStrings/utf8proc/tree/v2.12.0) | MIT and included Unicode/third-party notices |
| Eigen | [5.0.1 source archive](https://gitlab.com/libeigen/eigen/-/archive/5.0.1/eigen-5.0.1.tar.gz) | Primarily MPL-2.0; compatible file-specific licenses in COPYING.* |

## Eigen covered-source availability

Unmodified Eigen covered source is available at the exact source-archive link above. SHA-256: `e9c326dc8c05cd1e044c71f30f1b2e34a6161a3b6ecf445d56b53ff1669e3dec`. Copies of LICENSE and COPYING.MPL2/APACHE/BSD/MINPACK/README accompany the application. ONNX Runtime's own notices also retain its Eigen and other transitive component terms. MPL-covered files remain under MPL, including the source availability obligations; MIT applies to the independent original app code.

The model weights are distributed under their publisher's Apache-2.0 designation, not under the training dataset's license. No GigaSpeech dataset audio or synthetic test audio is redistributed. System fonts/SF Symbols are accessed through macOS and not bundled as font files. No Muse binary is included. The application icon is drawn by this project's AppKit script.
