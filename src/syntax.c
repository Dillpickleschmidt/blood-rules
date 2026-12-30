/** Transfer one syntax node at a time across the Blood FFI boundary. */
#include "tree_sitter/api.h"
#include <stdlib.h>
#include <string.h>

extern const TSLanguage *tree_sitter_blood(void);

typedef struct {
  uint64_t byte_start, byte_end, line, byte_column, last_line, size;
  uint32_t kind_id, field_id;
  uint8_t flags;
} BrRawNode;
_Static_assert(sizeof(BrRawNode) == 64, "RawNode must match the Blood record");

typedef struct {
  TSTree *tree;
  TSTreeCursor cursor;
  bool more;
} BrSession;

static TSTree *parse_tree(const char *source, uint32_t len) {
  TSParser *parser = ts_parser_new();
  if (!parser)
    return NULL;
  TSTree *tree = NULL;
  if (ts_parser_set_language(parser, tree_sitter_blood()))
    tree = ts_parser_parse_string(parser, NULL, source, len);
  ts_parser_delete(parser);
  return tree;
}

BrSession *br_open(const uint8_t *src, size_t len) {
  if (len > UINT32_MAX)
    return NULL;
  if (!src && len)
    return NULL;
  TSTree *tree = parse_tree(src ? (const char *)src : "", (uint32_t)len);
  if (!tree)
    return NULL;
  BrSession *session = malloc(sizeof(*session));
  if (!session) {
    ts_tree_delete(tree);
    return NULL;
  }
  session->tree = tree;
  session->cursor = ts_tree_cursor_new(ts_tree_root_node(tree));
  session->more = true;
  return session;
}

static bool advance(TSTreeCursor *cursor) {
  if (ts_tree_cursor_goto_first_child(cursor))
    return true;
  do {
    if (ts_tree_cursor_goto_next_sibling(cursor))
      return true;
  } while (ts_tree_cursor_goto_parent(cursor));
  return false;
}

int32_t br_next(BrSession *session, BrRawNode *out) {
  if (!session->more)
    return 0;
  TSNode node = ts_tree_cursor_current_node(&session->cursor);
  TSPoint start = ts_node_start_point(node);
  *out = (BrRawNode){
      .byte_start = ts_node_start_byte(node),
      .byte_end = ts_node_end_byte(node),
      .line = (uint64_t)start.row + 1,
      .byte_column = (uint64_t)start.column + 1,
      .last_line = (uint64_t)ts_node_end_point(node).row + 1,
      .size = ts_node_descendant_count(node),
      .kind_id = ts_node_symbol(node),
      .field_id = ts_tree_cursor_current_field_id(&session->cursor),
      .flags = ts_node_is_named(node) | ts_node_is_error(node) << 1 |
               ts_node_is_missing(node) << 2 | ts_node_has_error(node) << 3,
  };
  session->more = advance(&session->cursor);
  return 1;
}

void br_close(BrSession *session) {
  ts_tree_cursor_delete(&session->cursor);
  ts_tree_delete(session->tree);
  free(session);
}

uint64_t br_label(uint32_t table, uint32_t id, uint8_t *out, size_t cap) {
  const TSLanguage *language = tree_sitter_blood();
  const char *name = table ? ts_language_field_name_for_id(language, id)
                           : ts_language_symbol_name(language, id);
  if (!name)
    return 0;
  size_t len = strlen(name);
  if (cap >= len)
    memcpy(out, name, len);
  return len;
}
