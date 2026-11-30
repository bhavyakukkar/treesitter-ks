use (import "../src/_lib.ks").*;

includes();

# Create a parser
let mut parser = Parser.new();
@defer parser |> Parser.drop;

let json :: fn @call "C" () -> Language = use_language!("json");
let lang = json()
    # ensure grammar is parseable & compatible with this version of tree-sitter
    |> Language.to_compat
    |> Result.unwrap;

# Set the parser's language (JSON in this case).
&mut parser |> Parser.set_language(&lang);

# Build a syntax tree based on source code stored in a string.
let source_code = "[1, null]";
let tree :: Tree = &parser |> Parser.parse_string(.old_tree = :None, source_code);
@defer tree |> Tree.drop;

# Get the root node of the syntax tree.
let root_node :: Node = &tree |> Tree.root_node;

# Get some child nodes.
let array_node = &root_node |> Node.named_child(0);
let number_node = &array_node |> Node.named_child(0);

# Check that the nodes have the expected types.
if &root_node |> Node.type_of != "document" then panic("assertion failed");
if &array_node |> Node.type_of != "array" then panic("assertion failed");
if &number_node |> Node.type_of != "number" then panic("assertion failed");

# Check that the nodes have the expected child counts.
if &root_node |> Node.child_count != 1 then panic("assertion failed");
if &array_node |> Node.child_count != 5 then panic("assertion failed");
if &array_node |> Node.named_child_count != 2 then panic("assertion failed");
if &number_node |> Node.child_count != 0 then panic("assertion failed");

# Print the syntax tree as an S-expression.
let string = &root_node |> Node.string;
println!("Syntax tree: \(string)");

println!("json parsing works");
