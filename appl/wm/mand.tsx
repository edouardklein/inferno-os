import * as Surface from "kryon/host/surface";
import * as State from "mand_state";
import { Session } from "kryon/session";
import { PointerSample } from "kryon/tree_input";
import { TextAlign } from "kryon/text_align";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { TextField } from "kryon/tsx/text_field";
import { Image } from "kryon/tsx/image";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const pointer = PointerSample(session);
    if (pointer.released && !State.dragging && pointer.x >= 342.0 &&
        pointer.x < 402.0 && pointer.y >= 3.0 && pointer.y < 25.0) {
        State.ToggleFill();
    } else {
        State.HandleInput(session);
    }
    const input = State.Prepare(session);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.Height)},
        fill: State.grey}}/>;
    <Text session={session} props={{key: u64(2),
        bounds: {x: 4.0, y: 4.0, width: 44.0, height: 20.0}, text: "Depth",
        size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    const depth = TextField({session: session, state: nativeRef(State.depth_field),
        props: {key: u64(10), focus_id: s32(10),
            bounds: {x: 50.0, y: 3.0, width: 286.0, height: 22.0},
            max_bytes: s32(15), input: input}});
    if (depth.committed) { State.CommitDepth(); }
    <Box session={session} props={{key: u64(20),
        bounds: {x: 346.0, y: 8.0, width: 12.0, height: 12.0}, fill: State.light}}/>;
    <Box session={session} props={{key: u64(21),
        bounds: {x: 346.0, y: 8.0, width: 12.0, height: 1.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: u64(22),
        bounds: {x: 346.0, y: 8.0, width: 1.0, height: 12.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: u64(23),
        bounds: {x: 346.0, y: 19.0, width: 12.0, height: 1.0}, fill: State.black}}/>;
    <Box session={session} props={{key: u64(24),
        bounds: {x: 357.0, y: 8.0, width: 1.0, height: 12.0}, fill: State.black}}/>;
    if (State.params.fill) {
        <Box session={session} props={{key: u64(25),
            bounds: {x: 349.0, y: 11.0, width: 6.0, height: 6.0}, fill: State.check_fill}}/>;
    }
    <Text session={session} props={{key: u64(26),
        bounds: {x: 362.0, y: 4.0, width: 40.0, height: 20.0}, text: "Fill",
        size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    const top = float32(State.BarH);
    const width = float32(State.CanvasW + State.Border * s32(2));
    const height = float32(State.CanvasH + State.Border * s32(2));
    <Box session={session} props={{key: u64(30),
        bounds: {x: 0.0, y: top, width: width, height: 3.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: u64(31),
        bounds: {x: 0.0, y: top, width: 3.0, height: height}, fill: State.dark}}/>;
    <Box session={session} props={{key: u64(32),
        bounds: {x: 0.0, y: top + height - 3.0, width: width, height: 3.0}, fill: State.light}}/>;
    <Box session={session} props={{key: u64(33),
        bounds: {x: width - 3.0, y: top, width: 3.0, height: height}, fill: State.light}}/>;
    if (State.texture.id !== u32(0)) {
        <Image session={session} props={{key: u64(40), texture: State.texture,
            bounds: {x: float32(State.CanvasX), y: float32(State.CanvasY),
                width: float32(State.CanvasW), height: float32(State.CanvasH)},
            alt_text: "Fractal", tint: u32(4294967295), smooth: false}}/>;
    }
    if (State.dragging) {
        const x0 = State.drag_x0 < State.drag_x1 ? State.drag_x0 : State.drag_x1;
        const x1 = State.drag_x0 < State.drag_x1 ? State.drag_x1 : State.drag_x0;
        const y0 = State.drag_y0 < State.drag_y1 ? State.drag_y0 : State.drag_y1;
        const y1 = State.drag_y0 < State.drag_y1 ? State.drag_y1 : State.drag_y0;
        const x = float32(State.CanvasX + x0);
        const y = float32(State.CanvasY + y0);
        const w = float32(x1 - x0 + s32(1));
        const h = float32(y1 - y0 + s32(1));
        <Box session={session} props={{key: u64(50),
            bounds: {x: x, y: y, width: w, height: 1.0}, fill: State.light}}/>;
        <Box session={session} props={{key: u64(51),
            bounds: {x: x, y: y + h - 1.0, width: w, height: 1.0}, fill: State.light}}/>;
        <Box session={session} props={{key: u64(52),
            bounds: {x: x, y: y, width: 1.0, height: h}, fill: State.light}}/>;
        <Box session={session} props={{key: u64(53),
            bounds: {x: x + w - 1.0, y: y, width: 1.0, height: h}, fill: State.light}}/>;
    }
}

export function main(): s32 { return State.Run(Draw); }
