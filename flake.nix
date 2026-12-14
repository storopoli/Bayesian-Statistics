{
  description = "Bayesian Statistics flake with a shell";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  inputs.flake-utils.url = "github:numtide/flake-utils";
  inputs.treefmt-nix.url = "github:numtide/treefmt-nix";
  inputs.treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      treefmt-nix,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        treefmtEval = treefmt-nix.lib.evalModule pkgs ./treefmt.nix;

        # Typst with the Typst Universe packages imported by the slides,
        # taken from nixpkgs' typstPackages (pkgs/by-name/ty/typst).
        # Keep this list in sync with the `#import "@preview/..."` lines
        # in slides/ (transitive dependencies are pulled in automatically).
        typst-with-packages = pkgs.typst.withPackages (
          ps: with ps; [
            algo_0_3_6
            cetz_0_5_2
            cetz-plot_0_1_4
            polylux_0_4_0
          ]
        );

        # Fonts used by the slides (Fira Sans and Fira Mono, both bundled
        # in `fira`) plus a color emoji fallback.
        typst-fonts = pkgs.symlinkJoin {
          name = "typst-fonts";
          paths = with pkgs; [
            fira
            noto-fonts-color-emoji
          ];
        };

        # Tooling for each part of the course. CI uses the smaller `stan`
        # and `turing` shells so that Stan jobs don't fetch Julia and the
        # Typst toolchain (and vice versa).
        stanPackages = [ pkgs.cmdstan ];
        stanShellHook = ''
          export CMDSTAN_HOME="${pkgs.cmdstan}/opt/cmdstan"
        '';

        turingPackages = [ pkgs.julia-bin ];
        turingShellHook = ''
          export JULIA_NUM_THREADS="auto"
          export JULIA_PROJECT="turing"
        '';

        typstPackages = with pkgs; [
          # The unwrapped `typst` can download new `@preview` packages while
          # editing; `nix build` uses the pinned `typst-with-packages` above.
          typst
          typst-fonts
          typst-live
          typstyle
          tinymist
          hayagriva
        ];
        typstShellHook = ''
          export TYPST_FONT_PATHS="${typst-fonts}/share/fonts"
        '';
      in
      {
        formatter = treefmtEval.config.build.wrapper;

        checks = {
          formatting = treefmtEval.config.build.check self;

          typos = pkgs.runCommand "typos" { nativeBuildInputs = [ pkgs.typos ]; } ''
            cd ${self}
            typos
            touch $out
          '';
        };

        devShells = {
          default = pkgs.mkShell {
            packages =
              with pkgs;
              [
                bashInteractive
                # pdfpc # FIXME: broken on darwin
                typos
              ]
              ++ stanPackages
              ++ turingPackages
              ++ typstPackages;

            shellHook = stanShellHook + turingShellHook + typstShellHook;
          };

          stan = pkgs.mkShell {
            packages = stanPackages;
            shellHook = stanShellHook;
          };

          turing = pkgs.mkShell {
            packages = turingPackages;
            shellHook = turingShellHook;
          };
        };

        packages = {
          inherit typst-fonts;
          default = pkgs.stdenvNoCC.mkDerivation {
            name = "slides";

            src = self;

            nativeBuildInputs = [ typst-with-packages ];

            buildPhase = ''
              runHook preBuild
              # The typst wrapper sets TYPST_PACKAGE_CACHE_PATH to the
              # packages listed above, so no network access is needed.
              typst compile \
                --font-path ${typst-fonts}/share/fonts \
                --ignore-system-fonts \
                ./slides/slides.typ ./slides/slides.pdf
              # The MCMC animations page. Typst's HTML export is experimental
              # (it prints a warning) and the weekly flake.lock update may
              # change how it behaves: building the page here makes the
              # `Build Slides` check catch an update that breaks it.
              typst compile \
                --features html \
                --format html \
                --root ./slides \
                --font-path ${typst-fonts}/share/fonts \
                --ignore-system-fonts \
                ./slides/mcmc/animations.typ ./slides/mcmc-animations.html
              # The HTML deck (slides/html-deck.typ): one page per lecture, an
              # index and the bibliography, written to a directory by Typst's
              # bundle export, which is experimental like its HTML export (both
              # print warnings) and may change with the same updates, which
              # this build catches in the same way.
              typst compile \
                --features bundle,html \
                --format bundle \
                --root ./slides \
                --font-path ${typst-fonts}/share/fonts \
                --ignore-system-fonts \
                ./slides/html-deck.typ ./slides-html
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              mkdir -p $out
              cp ./slides/slides.pdf ./slides/mcmc-animations.html $out/
              # The deck links to the PDF as ../slides.pdf.
              cp -r ./slides-html $out/html
              runHook postInstall
            '';
          };
        };
      }
    );
}
