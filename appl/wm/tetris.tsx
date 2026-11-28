import * as Surface from "kryon/host/surface";
import * as State from "tetris_state";
import * as Game from "tetris_model";
import { Session } from "kryon/session";
import { Rectangle, RectangleIntersection } from "kryon/geometry";
import { Color } from "kryon/drawing_props";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";

function Bevel(session: Session, key: u64, x: float32, y: float32,
    width: float32, height: float32, depth: float32, sunken: boolean): void {
    const upper = sunken ? State.dark : State.light;
    const lower = sunken ? State.light : State.dark;
    <Box session={session} props={{key: key, bounds: {x: x, y: y + height - depth, width: width, height: depth}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(1), bounds: {x: x + width - depth, y: y, width: depth, height: height}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(2), bounds: {x: x, y: y, width: width - depth, height: depth}, fill: upper}}/>;
    <Box session={session} props={{key: key + u64(3), bounds: {x: x, y: y, width: depth, height: height - depth}, fill: upper}}/>;
}

function Block(session: Session, key: u64, left: s32, top: s32, fill: Color, clip: Rectangle): void {
    const outer = RectangleIntersection({x: float32(left), y: float32(top),
        width: float32(State.size + s32(1)), height: float32(State.size + s32(1))}, clip);
    const inner = RectangleIntersection({x: float32(left + s32(1)), y: float32(top + s32(1)),
        width: float32(State.size - s32(1)), height: float32(State.size - s32(1))}, clip);
    if (outer.width > 0.0 && outer.height > 0.0) {
        <Box session={session} props={{key: key, bounds: outer, fill: State.black}}/>;
    }
    if (inner.width > 0.0 && inner.height > 0.0) {
        <Box session={session} props={{key: key + u64(1), bounds: inner, fill: fill}}/>;
    }
}

function Label(session: Session, key: u64, text: string, left: float32, top: float32,
    width: float32, align: TextAlign): void {
    <Text session={session} props={{key: key, bounds: {x: left, y: top, width: width, height: float32(State.RowHeight)},
        text: text, size: s32(12), align: align, vertical_align: TextAlign.TextAlignCenter}}/>;
}

function DrawGame(session: Session): void {
    const width = State.BoardWidth();
    const height = State.BoardHeight();
    Bevel(session, u64(2), 0.0, 0.0, float32(width), float32(height), 2.0, true);
    const interior: Rectangle = {x: 2.0, y: 2.0, width: float32(width - s32(4)), height: float32(height - s32(4))};
    <Box session={session} props={{key: u64(7),
        bounds: {x: 2.0, y: float32(s32(2) + State.Boundary()), width: float32(width - s32(4)), height: 1.0},
        fill: State.light}}/>;
    for (let y = s32(0); y < Game.Height; y += s32(1)) {
        for (let x = s32(0); x < Game.Width; x += s32(1)) {
            const cell = State.game.cells[y * Game.Width + x];
            if (cell !== u8(0)) {
                Block(session, u64(s32(16) + (y * Game.Width + x) * s32(2)),
                    s32(2) + x * State.size, s32(2) + y * State.size, State.ShapeColor(s32(cell) - s32(1)), interior);
            }
        }
    }
    const blocks = Game.Blocks(State.game.current);
    for (let index = s32(0); index < s32(4); index += s32(1)) {
        const x = State.game.position.x + blocks[index * s32(2)];
        const y = State.game.position.y + blocks[index * s32(2) + s32(1)];
        Block(session, u64(s32(600) + index * s32(2)), s32(2) + x * State.size,
            s32(2) + y * State.size, State.ShapeColor(State.game.current.shape), interior);
    }
    const panel = width;
    const preview = State.PreviewSize();
    const left = panel + (State.Panel() - preview) / s32(2);
    const origin = Game.PreviewOrigin(State.game.next, State.size);
    const next = Game.Blocks(State.game.next);
    const area: Rectangle = {x: float32(left), y: 0.0, width: float32(preview), height: float32(preview)};
    for (let index = s32(0); index < s32(4); index += s32(1)) {
        Block(session, u64(s32(620) + index * s32(2)),
            left + origin.x + next[index * s32(2)] * State.size,
            origin.y + next[index * s32(2) + s32(1)] * State.size, State.ShapeColor(State.game.next.shape), area);
    }
    const names: [string, string, string] = ["Score", "Level", "Rows"];
    for (let index = s32(0); index < s32(3); index += s32(1)) {
        const top = preview + index * State.RowHeight;
        const right = panel + State.Panel();
        Label(session, u64(s32(640) + index * s32(8)), names[index],
            float32(panel + s32(3)), float32(top), 50.0, TextAlign.TextAlignStart);
        Bevel(session, u64(s32(641) + index * s32(8)), float32(right - s32(44)), float32(top),
            44.0, float32(State.RowHeight), 2.0, true);
        Label(session, u64(s32(646) + index * s32(8)), State.Metric(index),
            float32(right - s32(42)), float32(top), 37.0, TextAlign.TextAlignEnd);
    }
    if (State.mode === State.Over) {
        const cx = s32(2) + Game.Width * State.size / s32(2) + s32(4);
        const cy = s32(2) + Game.Height * State.size / s32(3) + s32(4);
        <Box session={session} props={{key: u64(700),
            bounds: {x: float32(cx - s32(43)), y: float32(cy - s32(11)), width: 86.0, height: 22.0}, fill: State.grey}}/>;
        Bevel(session, u64(701), float32(cx - s32(43)), float32(cy - s32(11)), 86.0, 22.0, 2.0, false);
        Bevel(session, u64(706), float32(cx - s32(41)), float32(cy - s32(9)), 82.0, 18.0, 2.0, true);
        Label(session, u64(711), "Game over", float32(cx - s32(39)), float32(cy - s32(9)), 78.0, TextAlign.TextAlignCenter);
    }
}

function DrawScores(session: Session): void {
    State.PrepareScores();
    const lefts: [s32, s32, s32, s32] = [s32(16), s32(96), s32(152), s32(208)];
    const widths: [s32, s32, s32, s32] = [s32(80), s32(56), s32(56), s32(40)];
    const bottom = s32(36) + State.listed * State.RowHeight;
    Bevel(session, u64(2), 10.0, 0.0, 244.0, float32(bottom + s32(22)), 4.0, false);
    Label(session, u64(7), "High Scores", 14.0, 0.0, 236.0, TextAlign.TextAlignCenter);
    Bevel(session, u64(8), 14.0, 18.0, 236.0, float32(State.RowHeight), 2.0, false);
    const headings: [string, string, string, string] = ["User", "Score", "Level", "Rows"];
    for (let column = s32(0); column < s32(4); column += s32(1)) {
        Label(session, u64(s32(13) + column), headings[column], float32(lefts[column]),
            18.0, float32(widths[column]), TextAlign.TextAlignCenter);
    }
    for (let row = s32(0); row < State.listed; row += s32(1)) {
        const top = s32(36) + row * State.RowHeight;
        const key = u64(s32(40) + row * s32(16));
        if (row === State.rank) {
            <Box session={session} props={{key: key + u64(15),
                bounds: {x: 16.0, y: float32(top + s32(2)), width: 232.0, height: 14.0}, fill: State.light}}/>;
        }
        Bevel(session, key, 14.0, float32(top), 236.0, float32(State.RowHeight), 2.0, true);
        for (let column = s32(0); column < s32(4); column += s32(1)) {
            Label(session, key + u64(4) + u64(column), State.ScoreCell(row, column),
                float32(lefts[column]), float32(top), float32(widths[column]), TextAlign.TextAlignCenter);
        }
    }
    const pointer = PointerSample(session);
    const pressed = State.button_held && pointer.down && pointer.x >= 95.0 && pointer.x < 170.0 &&
        pointer.y >= float32(bottom) && pointer.y < float32(bottom + State.RowHeight);
    Bevel(session, u64(300), 95.0, float32(bottom), 75.0, float32(State.RowHeight), 1.0, pressed);
    Label(session, u64(305), "New game", 95.0, float32(bottom), 75.0, TextAlign.TextAlignCenter);
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    if (!State.Prepare(session)) { return; }
    <Box session={session} props={{key: u64(1), bounds: TreeRootBounds(session), fill: State.grey}}/>;
    if (State.mode === State.HighScores) { DrawScores(session); } else { DrawGame(session); }
}

export function main(): s32 { return State.Run(Draw); }
