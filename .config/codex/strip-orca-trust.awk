# Drops [projects."…/orca/workspaces/…"] tables: Orca writes one per worktree it
# creates and deletes it with the worktree, and Codex already trusts a worktree
# through its main checkout. Blank lines are held back so a dropped table at the
# end of the file leaves no trailing blank line.
/^\[/ { skip = ($0 ~ /^\[projects\."[^"]*\/orca\/workspaces\//) }
skip { next }
/^[ \t]*$/ { blank = blank $0 "\n"; next }
{ printf "%s", blank; blank = ""; print }
