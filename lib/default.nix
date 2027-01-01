{
  seed,
  attempts,
  rng,
  maxLength,
  ...
}:
let
  lib = import ./lib.nix;

  applyGen =
    with export;
    gen: rng:
    if !(isGenerator gen) && builtins.isAttrs gen then
      (Attrs gen) rng
    else if builtins.isList gen then
      (List gen) rng
    else
      gen rng;

  recurseCond = x: builtins.isAttrs x && !(isProperty x);

  isProperty = value: value._type or null == "property";

  testList = test: builtins.foldl' (test': arg: test' arg) test;

  testOnce =
    property: rng:
    let
      inherit (property) gen test;
      generated = applyGen gen rng;
      inherit (generated) value;
      applied = if builtins.isList value then testList test value else test value;
    in
    {
      success = if builtins.isBool applied then applied else applied.expr == applied.expected;
      inherit (generated) rng value;
    };

  testProperty =
    property: rng:
    let
      tests = builtins.genericClosure {
        startSet = [
          {
            key = 0;
            inherit rng;
          }
        ];
        operator =
          prev:
          if prev.key > attempts then
            [ ]
          else
            let
              key = prev.key + 1;
              tested = testOnce property prev.rng;
              failure = {
                # Attempts are numbered from 1
                attempt = key;
                inherit (tested) value;
              };
              next = tested.rng;
            in
            builtins.seq next [
              (
                {
                  inherit key;
                  rng = builtins.trace failure.attempt next;
                }
                // (if tested.success then { } else { inherit failure; })
              )
            ];
      };

      failures = map ({ failure, ... }: failure) (builtins.filter (x: x ? failure) tests);

      value =
        if failures == [ ] then
          builtins.trace "${toString attempts} tests passed!" {
            expr = true;
            expected = true;
          }
        else
          {
            expr = false;
            expected = true;
          };

      last = builtins.elemAt tests (attempts - 1);
    in
    {
      inherit (last) rng;
      inherit value;
    };

  mkGen = gen: {
    _type = "generator";
    __functor = _: gen;
  };

  isGenerator = value: value._type or null == "generator";

  export = rec {

    # Property

    property = gen: test: {
      _type = "property";
      inherit gen test;
    };

    inherit testProperty;

    testProperties =
      tests:
      lib.mapAttrsRecursiveCond recurseCond (
        path: value:
        let
          rng' = rng.new (
            builtins.toJSON [
              seed
              path
            ]
          );
        in
        if isProperty value then (testProperty value rng').value else value
      ) tests;

    # Generators

    generator =
      gen: new:
      mkGen (
        rng:
        let
          applied = applyGen gen rng;
        in
        {
          inherit (applied) rng;
          value = new applied.value;
        }
      );

    from =
      gen: new:
      mkGen (
        rng:
        let
          first = applyGen gen rng;
          next = new first.value;
        in
        applyGen next first.rng
      );

    implementing =
      name: gen: value:
      gen // { ${name} = value; };

    Int = mkGen (rng: {
      rng = rng.next;
      value = rng.int.signed;
    });

    NonNegative =
      implementing "choose"
        (mkGen (rng: {
          rng = rng.next;
          value = rng.int.unsigned;
        }))
        (
          min: max: n:
          min + lib.mod n (max - min)
        );

    choose =
      gen: min: max:
      generator gen (gen.choose min max);

    List =
      list:
      mkGen (
        rng:
        let
          result = builtins.genericClosure {
            startSet = [
              {
                key = 0;
                inherit rng;
              }
            ];
            operator =
              prev:
              if prev.key == builtins.length list then
                [ ]
              else
                let
                  gen = builtins.elemAt list prev.key;
                  applied = applyGen gen prev.rng;
                  next = applied.rng;
                in
                builtins.seq next [
                  {
                    key = prev.key + 1;
                    rng = next;
                    inherit (applied) value;
                  }
                ];
          };

          last = builtins.elemAt result ((builtins.length result) - 1);
        in
        {
          inherit (last) rng;
          value = map (x: x.value) (builtins.tail result);
        }
      );

    vectorOf = n: gen: List (builtins.genList (_: gen) n);

    listOf = gen: from (choose NonNegative 0 maxLength) (n: vectorOf n gen);

    Attrs =
      attrs:
      mkGen (
        rng:
        let
          result = lib.mapAttrsRecursiveCondAccum recurseCond (
            rng: _: gen:
            let
              applied = applyGen gen rng;
              next = applied.rng;
              inherit (applied) value;
            in
            builtins.seq next (
              builtins.seq value {
                value = value;
                acc = next;
              }
            )
          ) rng attrs;
        in
        {
          rng = result.acc;
          value = result.result;
        }
      );

    Char =
      let
        chars = import ./ascii-list.nix;
      in
      generator (choose NonNegative 0 (builtins.length chars - 1)) (i: builtins.elemAt chars i);

    String = generator (listOf Char) (builtins.concatStringsSep "");

    # Misc

    sample = gen: ((vectorOf maxLength gen) rng).value;

  };

in
export
