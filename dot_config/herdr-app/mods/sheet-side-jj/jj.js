import { exec } from "herdr";

const nearest = "heads(::@ & bookmarks())";

// Ref-only reads never snapshot the working copy. A nested Git repo wins over
// the outer JJ workspace, such as when a pane is inside a Git submodule.
export async function jjAt(cwd, on, gitTop) {
  const run = args => exec("jj", ["--ignore-working-copy", "--no-pager", "--color=never", ...args], { cwd, on, timeout: 5000 }).catch(() => null);
  const root = await run(["root"]);
  if (root?.code !== 0) return null;
  const top = root.stdout.replace(/\r?\n$/, "").replace(/\\/g, "/");
  if (!top) return null;
  if (gitTop === undefined) {
    const git = await exec("git", ["rev-parse", "--path-format=absolute", "--show-toplevel"], { cwd, on, timeout: 5000 }).catch(() => null);
    gitTop = git?.code === 0 ? git.stdout.replace(/\r?\n$/, "") : null;
  }
  if (gitTop?.replace(/\\/g, "/").startsWith(`${top}/`)) return null;
  return { top, run };
}

export async function jjLabel(run) {
  const near = await run(["log", "--no-graph", "-r", nearest, "-T",
    'if(local_bookmarks.len() == 1, local_bookmarks.map(|b| b.name()).join("")) ++ "\\n"']);
  if (near?.code === 0 && /^[^\n]+\n$/.test(near.stdout)) {
    const bookmark = near.stdout.slice(0, -1);
    return { branch: bookmark, bookmark };
  }
  const change = await run(["log", "--no-graph", "-r", "@", "-T", '"@" ++ change_id.shortest(8)']);
  return { branch: (change?.code === 0 && change.stdout) || "jj", bookmark: null };
}

export async function jjAhead(run) {
  const changes = await run(["log", "--no-graph", "-r", `${nearest}..@ ~ empty()`, "-T", '"x"']);
  return changes?.code === 0 ? changes.stdout.length : 0;
}
