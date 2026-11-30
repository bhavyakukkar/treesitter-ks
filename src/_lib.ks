use std.StringBuilder;
use std.Ast;
use std.target.c.void_ptr;
use std.target.c.C_str;

const int32_to_uint32 = (i :: Int32) -> UInt32 => (
    let s = i |> to_string;
    &s |> as_str |> parse
);

module:

const includes = () => (
    @native "#include <tree_sitter/api.h>"
);

const use_language = (args :: Ast) => @comptime_only (
    let args :: ArrayList.t[Ast] = args |> Ast.get_comma_separated_list;
    let name = match args.[0] |> Ast.shape with (
        | :String fmt => match fmt.parts.[0] with (
            | :Content {.content} => content
            | _ => panic("Expected language string")
        )
        | _ => panic("Expected language string")
    );
    let name = &name |> as_str;
    `(
        @native ''{
            const TSLanguage *tree_sitter_\[](name)(void);
            tree_sitter_\[](name);
        }'' :: fn @call "C" () -> Language
    )
);

const LANGUAGE_VERSION = () -> UInt32 => @native "TREE_SITTER_LANGUAGE_VERSION";
const MIN_COMPATIBLE_LANGUAGE_VERSION = () -> UInt32 => @native "TREE_SITTER_MIN_COMPATIBLE_LANGUAGE_VERSION";

const Language = @opaque_type "const TSLanguage*";

const LanguageCompat = @opaque_type "const TSLanguage*";

const CompatError = newtype (
    | :NotParseable
    | :IncompatibleABI {
        .language :: UInt32,
        .library_range_inclusive :: {UInt32, UInt32},
    }
);

impl Language as module = (
    module:

    const to_compat = (self :: Language) -> Result.t[LanguageCompat, CompatError] => with_return (
        if not is_parseable(&self) then (
            return :Error :NotParseable;
        );

        let abi_vers = &self |> abi_version;
        if abi_vers > LANGUAGE_VERSION() or abi_vers < MIN_COMPATIBLE_LANGUAGE_VERSION() then (
            return :Error :IncompatibleABI {
                .language = abi_vers,
                .library_range_inclusive = {LANGUAGE_VERSION(), MIN_COMPATIBLE_LANGUAGE_VERSION()},
            };
        );

        :Ok (@native "\(self)")
    );

    const abi_version = (self :: &Language) -> UInt32 => (
        @native "ts_language_abi_version(\(self^))"
    );

    const is_parseable = (self :: &Language) -> Bool => (
        @native "ts_language_is_parseable(\(self^))"
    );
);

const Parser = @opaque_type "TSParser*";

impl Parser as module = (
    module:

    const new = () -> Parser => (
        @native "ts_parser_new()"
    );
    const drop = (self :: Parser) -> () => (
        @native "ts_parser_delete(\(self))";
    );

    const set_language = (self :: &mut Parser, language :: &LanguageCompat) => (
        let successful :: Bool = @native "ts_parser_set_language(\(self^), \(language^))";
        if not successful then (
            panic("Language is not parseable or has ABI incompatible with this version of tree-sitter");
        );
    );

    const parse_string = (
        self :: &Parser,
        .old_tree :: Option.t[type (&Tree)],
        string :: &str,
    ) -> Tree => (
        let old_tree :: void_ptr = match old_tree with (
            | :Some old_tree => @native "\(old_tree^)"
            | :None => @native "NULL"
        );
        let strlen = string |> String.length |> int32_to_uint32;
        let string :: C_str = @native "\(string).buf";
        @native ''ts_parser_parse_string(
            \(self^),
            \(old_tree),
            \(string),
            \(strlen)
        )''
    );
);

const Tree = @opaque_type "TSTree*";

impl Tree as module = (
    module:

    const drop = (self :: Tree) -> () => (
        @native "ts_tree_delete(\(self))";
    );

    const root_node = (self :: &Tree) -> Node => (
        @native "ts_tree_root_node(\(self^))"
    );
);

const Node = @opaque_type "TSNode";

impl Node as module = (
    module:

    const named_child = (self :: &Node, child_index :: UInt32) -> Node => (
        @native "ts_node_named_child(\(self^), \(child_index))"
    );
    const type_of = (self :: &Node) -> &str => (
        let typ :: C_str = @native "ts_node_type(\(self^))";
        typ |> C_str.to_str
    );
    const child_count = (self :: &Node) -> UInt32 => (
        @native "ts_node_child_count(\(self^))"
    );
    const named_child_count = (self :: &Node) -> UInt32 => (
        @native "ts_node_named_child_count(\(self^))"
    );
    # NOTE: returns `String` because caller responsible for `free`ing
    const string = (self :: &Node) -> String => (
        let s :: C_str = @native "ts_node_string(\(self^))";
        let strlen = s |> C_str.to_str |> String.length;

        # treat returned string as an already constructed String
        @native "String_from_raw_parts(\(s), \(strlen))"
    );
);
