let

  mkLibrary =
    old: inputs:
    let
      default = key: default: path: { ${key} = inputs.${key} or old.${path}.${key} or default; };

      combineDefaults = path: builtins.foldl' (acc: v: acc // (v path)) { };

      self = {

        config = combineDefaults "config" [
          (default "attempts" 100)
          (default "seed" (builtins.getEnv "NIXCHECK_SEED"))
          (default "rng" (import ./lib/rng.nix self.config.seed))
          (default "maxLength" 10)
        ];

        __functor = mkLibrary;

      };
    in
    self // (import ./lib self.config);

in
mkLibrary { } { }
