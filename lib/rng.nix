/**
  Random Number Generator
*/
let

  inherit (builtins)
    hashString
    seq
    substring
    ;

  # Should profile which algorithm is fastest. Maybe also add as config option.
  # `hashString` always returns a string of hexadecimal numbers.
  hash = hashString "sha1";

  /**
    Creates a new `rng` object, from a given seed.

    An `rng` object is simply an attrset with the shape:
    {
      int = {
        unsigned :: Int;
        signed :: Int;
      };

      next :: Rng;

      new = String -> Rng;
    }

    # Type
    ```
    mkRng :: String -> Rng
    ```
  */
  mkRng =
    seed:
    let
      # The seed for next
      digest = hash seed;
    in
    # We avoid long chains of unevaluated seeds
    seq digest {

      # Generate an integer of some kind, in this case limited to 32 bits.
      int =
        let
          hexDigits = 8;
          # We get a "random" 32-bit non-negative int from this "hack".
          # Very inspired by https://github.com/figsoda/rand-nix

          # We interpret a part of the hash as a number using `fromTOML`
          inherit (fromTOML "int=0x${substring 0 hexDigits (hash seed)}") int;
          signedLimit = -2147483648;
        in
        {
          # Non-negative "unsigned" integer
          unsigned = int;
          # Integer value in the 32-bit ranges
          signed = int + signedLimit;
        };

      next = mkRng digest;

      /**
        Create a new `rng` object.

        # Type
        ```
        new :: String -> Rng
        ```
      */
      new = mkRng;
    };

in
mkRng
