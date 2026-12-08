// A globe's map through the contract itself (ada_encyclopedia/src/lib/stickers.ts, globe-tape.ts, tape-wall.ts), on the
// cases tools/probes/stickers_globe_parity.py writes, in the structure tools/probes/stickers_globe_map.gd writes from the
// game's port: the two are compared number for number.
//
//   ../ada_encyclopedia/node_modules/.bin/tsx tools/probes/stickers_globe_map_runner.ts <cases> <out>
import fs from 'node:fs';
import {globeAxes, globeArc, globeChart, globePoint, globePose, globeRadius, isGlobe, type Vec3} from '../../../ada_encyclopedia/src/lib/stickers';
import {tapeFrame, tapePoint, wallToChart} from '../../../ada_encyclopedia/src/lib/globe-tape';
import {CAP_SHARE, INKS, TAPES} from '../../../ada_encyclopedia/src/lib/tape-wall';

type Cases = {
  boards: {h: number}[]; points: [number, number][]; ups: Vec3[]; sphere: Vec3[]; pairs: [[number, number], [number, number]][];
  walls: {w: number; h: number}[]; pieces: {at: [number, number]; turn: number}[]; uv: [number, number, number][]; flags: unknown[];
};
const cases = JSON.parse(fs.readFileSync(process.argv[2], 'utf8')) as Cases;
const out: Record<string, unknown[]> = {axes: [], point: [], pose: [], chart: [], chart_back: [], arc: [], tape: [], radius: [], is_globe: []};
for (const b of cases.boards) {
  const axes: unknown[] = [], point: unknown[] = [], pose: unknown[] = [], back: unknown[] = [];
  for (const p of cases.points) {
    const a = globeAxes(b, p[0], p[1]);
    axes.push([a.east, a.north, a.out]);
    point.push(globePoint(b, p[0], p[1], 0.004));
    pose.push(cases.ups.map((up, ui) => { const g = globePose(b, [p[0], p[1], 0.01 * ui], up); return [g.at, g.n, g.up]; }));
    back.push(globeChart(b, globePoint(b, p[0], p[1], 0.3)));
  }
  out.axes.push(axes);
  out.point.push(point);
  out.pose.push(pose);
  out.chart.push(cases.sphere.map(s => globeChart(b, s)));
  out.chart_back.push(back);
  out.arc.push(cases.pairs.map(k => globeArc(b, k[0], k[1], 0.004, 8)));
  out.tape.push(cases.walls.map(w => cases.pieces.map(c => {
    const f = tapeFrame(b, w, c);
    return {chart: wallToChart(w, c.at), frame: [f.c, f.t, f.s], pts: cases.uv.map(uv => tapePoint(b, f, uv[0], uv[1], uv[2]))};
  })));
  out.radius.push(globeRadius(b));
}
out.is_globe = cases.flags.map(raw => isGlobe(raw as {globe?: boolean}));
const rolls: Record<string, [string, number]> = {};
for (const [id, t] of Object.entries(TAPES)) rolls[id] = [t.colour.toLowerCase(), t.opacity];
fs.writeFileSync(process.argv[3], JSON.stringify({...out, tapes: rolls, cap_share: CAP_SHARE, ink: INKS.black}));
