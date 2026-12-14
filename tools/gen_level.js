// Builds main/main.collection (crash lane, stands, crowd, two puppets,
// camera, game director, audio), the fx prototypes and game/arena.lua.
// Code is the source of truth: re-run after edits.
//
//   node tools/gen_level.js
//
// Lessons carried over from Ragdoll-Rumble:
// - 3D collision shapes ignore game object scale: colliders stay at scale 1
//   and their half extents are written explicitly.
// - Collision masks are repeated `mask:` fields, never a comma list.
// - Each puppet has its own group (p1, p2) so its parts do not collide with
//   each other but do collide with the other puppet and the ground.
const fs = require("fs");
const path = require("path");

const ROOT = path.resolve(__dirname, "..");
const PUPPET_GROUPS = ["p1", "p2"];
const WALL_RESTITUTION = 0.55;

const q = (s) => '"' + s.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, "\\n") + '"';
const v3 = (name, [x, y, z]) => `${name} {\n  x: ${num(x)}\n  y: ${num(y)}\n  z: ${num(z)}\n}\n`;
const quat = (name, [x, y, z, w]) => `${name} {\n  x: ${num(x)}\n  y: ${num(y)}\n  z: ${num(z)}\n  w: ${num(w)}\n}\n`;
function num(v) {
  const r = Math.round(v * 10000) / 10000;
  return Number.isInteger(r) ? r.toFixed(1) : String(r);
}
const yawQuat = (a) => [0, Math.sin(a / 2), 0, Math.cos(a / 2)];

function model(mesh, material, { id = "model", textures = true } = {}) {
  let d = `mesh: "/assets/meshes/${mesh}.gltf"\nname: "${id}"\nmaterials {\n  name: "default"\n  material: "/assets/materials/${material}.material"\n`;
  if (textures) d += `  textures {\n    sampler: "tex0"\n    texture: "/assets/textures/palette.png"\n  }\n`;
  d += "}\n";
  return `embedded_components {\n  id: "${id}"\n  type: "model"\n  data: ${q(d)}\n}\n`;
}

function collider({ type = "STATIC", mass = 0, friction = 0.8, restitution = 0, group, masks, half, ld = 0.1, ad = 0.3, at = [0, 0, 0] }) {
  let d = `collision_shape: ""\ntype: COLLISION_OBJECT_TYPE_${type}\nmass: ${num(mass)}\nfriction: ${num(friction)}\nrestitution: ${num(restitution)}\ngroup: "${group}"\n`;
  for (const m of masks) d += `mask: "${m}"\n`;
  d += `embedded_collision_shape {\n  shapes {\n    shape_type: TYPE_BOX\n    position { x: ${num(at[0])} y: ${num(at[1])} z: ${num(at[2])} }\n    rotation { x: 0.0 y: 0.0 z: 0.0 w: 1.0 }\n    index: 0\n    count: 3\n  }\n`;
  d += `  data: ${num(half[0])}\n  data: ${num(half[1])}\n  data: ${num(half[2])}\n}\n`;
  d += `linear_damping: ${num(ld)}\nangular_damping: ${num(ad)}\nlocked_rotation: false\nbullet: false\n`;
  return `embedded_components {\n  id: "co"\n  type: "collisionobject"\n  data: ${q(d)}\n}\n`;
}

const script = (p, id = "script") => `components {\n  id: "${id}"\n  component: "${p}"\n}\n`;

let out = [];
let blockN = 0;
function begin() {
  out = [];
  blockN = 0;
}
function save(file, name) {
  const text = `name: "${name}"\nscale_along_z: 0\n` + out.join("");
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text);
  return text;
}
function inst(id, data, { p = [0, 0, 0], r = [0, 0, 0, 1], s = [1, 1, 1], children = [] } = {}) {
  let t = `embedded_instances {\n  id: "${id}"\n`;
  for (const c of children) t += `  children: "${c}"\n`;
  t += `  data: ${q(data)}\n`;
  t += v3("position", p).replace(/^/gm, "  ").replace(/^  $/gm, "");
  t += quat("rotation", r).replace(/^/gm, "  ").replace(/^  $/gm, "");
  t += v3("scale3", s).replace(/^/gm, "  ").replace(/^  $/gm, "");
  t += "}\n";
  out.push(t.replace(/\n\n/g, "\n"));
}

const GROUND_MASKS = ["prop", ...PUPPET_GROUPS];

// visual block, scaled; optional static collider in a separate unscaled GO
function block(color, center, size, { solid = false, material = "lit", ry = 0, restitution = 0, friction = 0.8 } = {}) {
  const id = `blk${++blockN}`;
  inst(id, model("block_" + color, material, { textures: material !== "building" }), { p: center, s: size, r: yawQuat(ry) });
  if (solid) {
    inst(id + "_co", collider({ group: "ground", masks: GROUND_MASKS, half: size.map((v) => v / 2), restitution, friction }), { p: center });
  }
}

// ---------------------------------------------------------------- lane
// The fight runs along X. Two fighters start at x = -5.5 and +5.5, meet at 0.
begin();

const LANE_HALF = 5.5;
const FLOOR_X = 9.5;
const FLOOR_Z = 3.4;

// floor: dark track with two bright runner strips and a centre circle
inst("street_co", collider({ group: "ground", masks: GROUND_MASKS, half: [FLOOR_X, 0.5, FLOOR_Z], friction: 0.9 }), { p: [0, -0.5, 0] });
block("tar", [0, -0.15, 0], [FLOOR_X * 2, 0.3, FLOOR_Z * 2]);
for (const s of [-1, 1]) {
  block("tar_l", [0, 0.004, s * 1.15], [FLOOR_X * 2 - 0.8, 0.012, 0.9]);
  block("white", [0, 0.01, s * 1.72], [FLOOR_X * 2 - 0.8, 0.014, 0.1]);
  block("white", [0, 0.01, s * 0.58], [FLOOR_X * 2 - 0.8, 0.014, 0.1]);
}
// start lines and the centre line
for (const x of [-LANE_HALF, LANE_HALF]) {
  block("yellow", [x, 0.012, 0], [0.16, 0.016, 2.6]);
}
block("yellow", [0, 0.012, 0], [0.1, 0.016, 3.0]);
// centre circle made of short dashes
for (let i = 0; i < 16; i++) {
  const a = (i / 16) * Math.PI * 2;
  block(i % 2 ? "yellow" : "white", [Math.cos(a) * 1.35, 0.014, Math.sin(a) * 1.35], [0.28, 0.016, 0.1], { ry: -a });
}

// inflatable side walls: bouncy, low, so the ragdoll rebounds
for (const s of [-1, 1]) {
  for (let i = 0; i < 6; i++) {
    const x = -6.0 + i * 2.4;
    block(i % 2 ? "white" : "red", [x, 0.32, s * 3.0], [2.35, 0.64, 0.34], { solid: true, restitution: WALL_RESTITUTION, friction: 0.5 });
  }
}
// end curbs, low enough for the portrait camera outside the lane to see over
for (const s of [-1, 1]) {
  block("yellow", [s * 6.55, 0.22, 0], [0.4, 0.44, 5.9], { solid: true, restitution: 0.45, friction: 0.6 });
  block("white", [s * 6.55, 0.45, 0], [0.44, 0.04, 6.1]);
}

// ---------------------------------------------------------------- stands + crowd
// One stepped stand behind each wall with a single row of crowd cubes on top
// (visual only). Kept small: every block is a draw call in both render passes.
const CROWD = ["red", "orange", "yellow", "white", "brick", "metal", "tar_l", "concrete_l"];
let seed = 20261214;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
for (const s of [-1, 1]) {
  block("concrete", [0, 0.35, s * 4.2], [13.4, 0.7, 1.5], { solid: false });
  block("dark", [0, 0.72, s * 4.2], [13.4, 0.06, 1.5]);
  for (let i = 0; i < 11; i++) {
    const x = -5.5 + i * 1.1 + (rnd() - 0.5) * 0.2;
    const c = CROWD[Math.floor(rnd() * CROWD.length)];
    block(c, [x, 0.98, s * 4.2 + (rnd() - 0.5) * 0.15], [0.5, 0.56, 0.5], { ry: rnd() * 0.6 });
    block("white", [x, 1.32, s * 4.2], [0.24, 0.12, 0.2]);
  }
}

// floodlight towers at the far corners
for (const [x, z] of [[-7.0, -6.4], [7.0, -6.4], [-7.0, 6.4], [7.0, 6.4]]) {
  block("dark", [x, 2.4, z], [0.22, 4.8, 0.22], { solid: true });
  block("yellow", [x, 4.7, z], [0.9, 0.5, 0.5]);
  block("white", [x, 4.7, z + Math.sign(z) * 0.28], [0.7, 0.3, 0.1]);
}

// sponsor boards live only outside the portrait camera's near end, on the far side
// The board is solid: a ring-out (game.script) slams the loser into it.
for (const s of [1]) {
  block("dark", [s * 8.4, 1.2, 0], [0.3, 2.4, 7.6], { solid: true, restitution: 0.35, friction: 0.5 });
  block("yellow", [s * 8.2, 1.9, 0], [0.16, 0.4, 6.8]);
  block("white", [s * 8.2, 1.1, 0], [0.16, 0.22, 6.8]);
}

// invisible backstop at the near end (no board there: the portrait camera
// looks down the lane from this side), so a ring-out stays on screen
inst("backstop_co", collider({ group: "ground", masks: GROUND_MASKS, half: [0.3, 3, 4], restitution: 0.3 }), { p: [-9.9, 2.5, 0] });

// street far below, in case a body ever escapes the lane
inst("under_co", collider({ group: "ground", masks: GROUND_MASKS, half: [120, 1, 120] }), { p: [0, -40, 0] });
block("dark", [0, -39.5, 0], [240, 1, 240]);

// ---------------------------------------------------------------- puppets
// Layout relative to the feet; tools/gen_assets.js builds the meshes from it.
const PARTS = [
  { name: "torso", mesh: "torso", pos: [0, 1.7, 0], half: [0.35, 0.5, 0.2], mass: 8, friction: 0.7 },
  { name: "head", mesh: "head", pos: [0, 2.41, 0], half: [0.21, 0.21, 0.21], mass: 2, friction: 0.6 },
  { name: "arm_l", mesh: "arm", pos: [-0.43, 1.8, 0], half: [0.08, 0.4, 0.08], mass: 2.5, friction: 0.6 },
  { name: "arm_r", mesh: "arm", pos: [0.43, 1.8, 0], half: [0.08, 0.4, 0.08], mass: 2.5, friction: 0.6 },
  { name: "thigh_l", mesh: "thigh", pos: [-0.18, 0.9, 0], half: [0.1, 0.3, 0.1], mass: 1.2, friction: 0.7 },
  { name: "thigh_r", mesh: "thigh", pos: [0.18, 0.9, 0], half: [0.1, 0.3, 0.1], mass: 1.2, friction: 0.7 },
  { name: "shin_l", mesh: "shin", pos: [-0.18, 0.3, 0], half: [0.09, 0.3, 0.09], mass: 0.9, friction: 0.9 },
  { name: "shin_r", mesh: "shin", pos: [0.18, 0.3, 0], half: [0.09, 0.3, 0.09], mass: 0.9, friction: 0.9 },
];
PUPPET_GROUPS.forEach((g, i) => {
  const sx = -LANE_HALF + i * LANE_HALF * 2, sz = 0, sy = 0;
  for (const part of PARTS) {
    const [lx, ly, lz] = part.pos;
    inst(`${g}_${part.name}`, model(part.mesh, "toon") + collider({
      type: "DYNAMIC", mass: part.mass, friction: part.friction, group: g,
      masks: ["ground", "prop", ...PUPPET_GROUPS.filter((o) => o !== g)], half: part.half,
    }), { p: [sx + lx, sy + ly, sz + lz] });
  }
});

// ---------------------------------------------------------------- systems
const factory = (id, proto) => `embedded_components {\n  id: "${id}"\n  type: "factory"\n  data: ${q(`prototype: "${proto}"\n`)}\n}\n`;
inst("game", script("/main/game.script") +
  factory("puff", "/main/fx_puff.go") + factory("spark", "/main/fx_spark.go") + factory("pet", "/main/pet.go"));
inst("camera", script("/main/camera.script") +
  `embedded_components {\n  id: "camera"\n  type: "camera"\n  data: ${q("aspect_ratio: 1.7777778\nfov: 0.8\nnear_z: 0.1\nfar_z: 400.0\nauto_aspect_ratio: 1\northographic_zoom: 1.0\n")}\n}\n`,
  { p: [0, 5.4, 10], r: [-0.27, 0, 0, 0.96], children: ["sky"] });
inst("sky", model("sky_quad", "sky", { textures: false }), { p: [0, 0, -1] });
// audio is a referenced prototype, exactly like Ragdoll-Rumble
out.push(`instances {\n  id: "audio"\n  prototype: "/main/audio.go"\n  position {\n    x: 0.0\n    y: 0.0\n    z: 0.0\n  }\n}\n`);

const collection = save(path.join(ROOT, "main", "main.collection"), "main");

// fx prototypes: plain lit models, pooled by game.script
fs.writeFileSync(path.join(ROOT, "main", "fx_puff.go"), model("puff", "lit"));
fs.writeFileSync(path.join(ROOT, "main", "fx_spark.go"), model("spark", "lit"));
fs.writeFileSync(path.join(ROOT, "main", "pet.go"), model("pet", "lit"));

// ---------------------------------------------------------------- game/arena.lua
const lua = `-- Generated by tools/gen_level.js. Do not edit.\n` +
  `-- parts: puppet collider layout in local space, shared with the meshes.\n` +
  `return {\n\tlist = {\n\t\t{\n\t\t\tid = "lane",\n\t\t\tcrates = 0,\n\t\t\tbounds = { hx = ${FLOOR_X}, hz = ${FLOOR_Z} },\n\t\t\tspawns = { { x = -${LANE_HALF}, z = 0 }, { x = ${LANE_HALF}, z = 0 } },\n\t\t\tduel = { { x = -${LANE_HALF}, z = 0 }, { x = ${LANE_HALF}, z = 0 } },\n\t\t\twalk = { { ${-FLOOR_X}, ${FLOOR_X}, ${-FLOOR_Z}, ${FLOOR_Z} } },\n\t\t\tnav = {},\n\t\t},\n\t},\n` +
  `\tparts = {\n${PARTS.map((p) => `\t\t{ name = "${p.name}", x = ${p.pos[0]}, y = ${p.pos[1]}, z = ${p.pos[2]}, hx = ${p.half[0]}, hy = ${p.half[1]}, hz = ${p.half[2]} },`).join("\n")}\n\t},\n}\n`;
fs.writeFileSync(path.join(ROOT, "game", "arena.lua"), lua);

console.log(`main.collection: ${out.length} objects, ${(collection.length / 1024).toFixed(1)} KB`);
