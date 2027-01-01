let

  hash = builtins.hashString "sha1";

  mkRng =
    seed:
    let
      digest = hash seed;
    in
    builtins.seq digest {

      int =
        let
          hexDigits = 8;
          inherit (fromTOML "int=0x${builtins.substring 0 hexDigits (hash seed)}") int;
          signedLimit = -2147483648;
        in
        {
          unsigned = int;
          signed = int + signedLimit;
        };

      next = mkRng digest;

      new = mkRng;
    };

in
mkRng
