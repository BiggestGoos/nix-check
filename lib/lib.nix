let

  mapAttrsRecursiveCondAccum =
    cond: func: acc:
    let
      empty = acc: {
        inherit acc;
        result = { };
      };
      go =
        path: acc': attrs:
        builtins.foldl' (
          { acc, result }:
          name:
          let
            newPath = path ++ [ name ];
            value = attrs.${name};
            new = if cond value then go newPath (empty acc) value else func acc newPath value;
          in
          {
            inherit (new) acc;
            result = result // {
              ${name} = new.result or new.value;
            };
          }
        ) acc' (builtins.attrNames attrs);
    in
    go [ ] (empty acc);

in
{
  inherit mapAttrsRecursiveCondAccum;

  mapAttrsRecursiveCond =
    cond: func: attrs:
    (mapAttrsRecursiveCondAccum cond (_: path: name: {
      acc = null;
      value = func path name;
    }) null attrs).result;

  mod = base: int: base - (int * (builtins.div base int));
}
