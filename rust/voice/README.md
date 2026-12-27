# Processing of the voice

Everything the microphone goes through before a call: cut tops, hum, bursts of "b" and "p", noise, keys and the
mouse, volume, words louder than the others, background between words, limiter. Start with `src/chain.rs`; the
levels are in `src/voice.rs` (`Settings`). The app uses it through `rust/src/mic/fresh.rs`.

Without the feature `native` this is pure Rust. With it `src/native.rs` runs two networks:

| Where | What | Licence |
|---|---|---|
| `models/dpdfnet2.onnx` | DPDFNet-2 for 48 kHz (Ceva, DPDFNet 0.6.0, `dpdfnet2_48khz_hr.onnx`, unchanged): removes noise. Needs ONNX Runtime (Microsoft, MIT) | Apache 2.0, `models/LICENSE-DPDFNET` |
| `bbwenet/` | BBWENet from Opus 1.6.1 (Xiph.Org and others, only the needed files, unchanged; `bbwenet.c` is ours): draws the sound above 8 kHz for microphones of 16 kHz | BSD, `bbwenet/LICENSE-OPUS` |

Delay: 67 ms, 50 of them is DPDFNet; without noise removal 17 ms. After two seconds without a voice the network
sleeps, so while a person listens the load is about 3 % of a core, in speech about 20 %.

A recording can be processed with `examples/file.rs`.
