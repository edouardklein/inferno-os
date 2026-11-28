import * as Surface from "kryon/host/surface";
import * as State from "bounce_state";
import { Session } from "kryon/session";
import { Vector2 } from "kryon/geometry";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Shape, Circle } from "kryon/tsx/shape";

function Ridge(session: Session, key: u64, x: float32, y: float32,
    width: float32, height: float32): void {
    <Box session={session} props={{key: key, bounds: {x: x, y: y, width: width, height: 1.0}, fill: State.light}}/>;
    <Box session={session} props={{key: key + u64(1), bounds: {x: x, y: y, width: 1.0, height: height}, fill: State.light}}/>;
    <Box session={session} props={{key: key + u64(2), bounds: {x: x + 1.0, y: y + 1.0, width: width - 2.0, height: 1.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: key + u64(3), bounds: {x: x + 1.0, y: y + 1.0, width: 1.0, height: height - 2.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: key + u64(4), bounds: {x: x + 1.0, y: y + height - 2.0, width: width - 2.0, height: 1.0}, fill: State.light}}/>;
    <Box session={session} props={{key: key + u64(5), bounds: {x: x + width - 2.0, y: y + 1.0, width: 1.0, height: height - 2.0}, fill: State.light}}/>;
    <Box session={session} props={{key: key + u64(6), bounds: {x: x, y: y + height - 1.0, width: width, height: 1.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: key + u64(7), bounds: {x: x + width - 1.0, y: y, width: 1.0, height: height}, fill: State.dark}}/>;
}

function ToolbarButton(session: Session, which: s32): void {
    const x: float32 = which === s32(0) ? 2.0 : 26.0;
    const y: float32 = 3.0;
    const width: float32 = 20.0;
    const height: float32 = 18.0;
    const key = u64(s32(100) + which * s32(10));
    const pointer = PointerSample(session);
    const over = State.Inside(pointer.x, pointer.y, s32(x), s32(3), s32(20), s32(18));
    const sunken = State.held === which && over;
    const upper = sunken ? State.dark : State.light;
    const lower = sunken ? State.light : State.dark;
    <Box session={session} props={{key: key, bounds: {x: x, y: y, width: width, height: height},
        fill: over ? State.pressed_face : State.grey}}/>;
    <Box session={session} props={{key: key + u64(1), bounds: {x: x, y: y + height - 1.0, width: width, height: 1.0}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(2), bounds: {x: x + width - 1.0, y: y, width: 1.0, height: height}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(3), bounds: {x: x, y: y, width: width - 1.0, height: 1.0}, fill: upper}}/>;
    <Box session={session} props={{key: key + u64(4), bounds: {x: x, y: y, width: 1.0, height: height - 1.0}, fill: upper}}/>;
    <Text session={session} props={{key: key + u64(6), bounds: {x: x, y: y, width: width, height: height},
        text: which === s32(0) ? "<" : ">", size: s32(12),
        align: TextAlign.TextAlignCenter, vertical_align: TextAlign.TextAlignCenter}}/>;
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    State.Prepare(session);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.Height)}, fill: State.grey}}/>;
    ToolbarButton(session, s32(0));
    ToolbarButton(session, s32(1));
    <Text session={session} props={{key: u64(2),
        bounds: {x: 52.0, y: 0.0, width: 200.0, height: float32(State.BarHeight)},
        text: State.Label(), size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    <Box session={session} props={{key: u64(3),
        bounds: {x: 0.0, y: float32(State.BarHeight), width: float32(State.CanvasWidth + s32(4)),
            height: float32(State.CanvasHeight + s32(4))}, fill: State.light}}/>;
    Ridge(session, u64(4), 0.0, float32(State.BarHeight),
        float32(State.CanvasWidth + s32(4)), float32(State.CanvasHeight + s32(4)));
    for (let at = s32(4); at < State.board.line_count; at += s32(1)) {
        const line = State.board.lines[at];
        <Shape session={session} props={{key: u64(s32(1000) + at * s32(2)),
            start: {x: float32(line.x1) + float32(State.OriginX), y: float32(line.y1) + float32(State.OriginY)},
            end: {x: float32(line.x2) + float32(State.OriginX), y: float32(line.y2) + float32(State.OriginY)},
            thickness: 3.0, color: State.black}}/>;
    }
    for (let at = s32(0); at < State.board.ball_count; at += s32(1)) {
        if (!State.lost[at]) {
            const ball = State.board.balls[at];
            const center: Vector2 = {x: float32(s32(ball.x) + State.OriginX) + 0.5,
                y: float32(s32(ball.y) + State.OriginY) + 0.5};
            <Circle session={session} props={{key: u64(s32(200) + at * s32(2)),
                center: center, radius: 4.5, fill: State.black}}/>;
            <Circle session={session} props={{key: u64(s32(201) + at * s32(2)),
                center: center, radius: 3.5, fill: State.BallColor(at)}}/>;
        }
    }
}

export function main(): s32 { return State.Run(Draw); }
