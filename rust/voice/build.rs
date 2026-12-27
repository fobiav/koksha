//! Compiles BBWENet from the sources of Opus (`bbwenet/`).

fn main() {
    println!("cargo:rerun-if-changed=bbwenet");
    #[cfg(feature = "native")]
    {
        let from = std::path::Path::new("bbwenet");
        let msvc = std::env::var("CARGO_CFG_TARGET_ENV").is_ok_and(|e| e == "msvc");
        // MSVC has no arrays of variable length.
        let arrays = if msvc { "USE_ALLOCA" } else { "VAR_ARRAYS" };
        let mut build = cc::Build::new();
        for folder in ["dnn", "include", "celt", "silk", "silk/float", "."] {
            build.include(from.join(folder));
        }
        for (name, value) in [
            ("DISABLE_LACE", None),
            ("DISABLE_NOLACE", None),
            ("ENABLE_OSCE", None),
            ("ENABLE_OSCE_BWE", None),
            ("ENABLE_DEEP_PLC", None),
            ("OPUS_BUILD", None),
            ("FLOATING_POINT", None),
            (arrays, None),
        ] {
            build.define(name, value);
        }
        let files = [
            "bbwenet.c",
            "dnn/osce.c",
            "dnn/osce_features.c",
            "dnn/bbwenet_data.c",
            "dnn/nndsp.c",
            "dnn/nnet.c",
            "dnn/nnet_default.c",
            "dnn/parse_lpcnet_weights.c",
            "dnn/freq.c",
            "dnn/lpcnet_tables.c",
            "celt/kiss_fft.c",
            "celt/celt_lpc.c",
            "celt/mathops.c",
            "celt/pitch.c",
            "celt/entcode.c",
        ];
        build
            .files(files.map(|f| from.join(f)))
            .opt_level(3)
            .warnings(false)
            .compile("koksha_bbwenet");
    }
}
