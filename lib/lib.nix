/**
  Assorted functions in lieu of the real lib.
*/
let
  inherit (builtins)
    isAttrs
    attrNames
    div
    ;
in
rec {

  /**
    Maps recursively into an attrset, depending on the given condition,
    and pass along an accumulator.

    # Inputs

    cond
    : The condition that decides whether to recurse into a value, or not.
      This will only be attempted for values that `isAttrs` returns true for.
      If `cond` returns true, recurses, if false, it doesn't. `cond` only
      receives the value at some place in the attrs.

    func
    : The function to map over the attrset. The function should return an attrset
      consisting of the new accumulator value, and the value for that path.
      In order, `func` is given: The current accumulator,
      the path (list of keys) and the value.

    acc
    : The starting value of the accumulator.

    attrs
    : The attrset to map over.

    # Type

    ```
    mapAttrsRecursiveCondAccum :: (Any -> Bool) -> (Any -> [String] -> Any -> { acc :: Any, value :: Any }) -> Any -> {...} -> { acc :: Any, value :: {...} }
    ```
  */
  mapAttrsRecursiveCondAccum =
    cond: func: acc:
    let
      test = value: isAttrs value && cond value;
      # Starting point for some attrset
      empty = acc: {
        inherit acc;
        value = { };
      };
      go =
        path: acc': attrs:
        assert isAttrs attrs || throw "mapAttrsRecursiveCondAccum: the given value is not an attrs!";
        builtins.foldl' (
          { acc, value }:
          name:
          let
            newPath = path ++ [ name ];
            value' = attrs.${name};
            new = if test value' then go newPath (empty acc) value' else func acc newPath value';
          in
          assert
            (new ? acc && new ? value)
            || throw "mapAttrsRecursiveCondAccum: malformed return from mapped function!";
          {
            inherit (new) acc;
            value = value // {
              ${name} = new.value;
            };
          }
        ) acc' (attrNames attrs);
    in
    go [ ] (empty acc);

  /**
    Maps recursively into an attrset, depending on the given condition.

    # Inputs

    cond
    : The condition that decides whether to recurse into a value, or not.
      This will only be attempted for values that `isAttrs` returns true for.
      If `cond` returns true, recurses, if false, it doesn't. `cond` only
      receives the value at some place in the attrs.

    func
    : The function to map over the attrset. The function should return the new value.
      In order, `func` is given: The path (list of keys) and the value.

    acc
    : The starting value of the accumulator.

    attrs
    : The attrset to map over.

    # Type

    ```
    mapAttrsRecursiveCond :: (Any -> Bool) -> ([String] -> Any -> Any) -> {...} -> {...}
    ```
  */
  mapAttrsRecursiveCond =
    cond: func: attrs:
    builtins.addErrorContext "while mapping with `mapAttrsRecursiveCond`"
      (mapAttrsRecursiveCondAccum cond (_: path: name: {
        acc = null;
        value = func path name;
      }) null attrs).value;

  # Ripped from noogle
  mod = base: int: base - (int * (div base int));
}
