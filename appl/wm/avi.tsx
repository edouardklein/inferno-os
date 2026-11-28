import * as Surface from "kryon/host/surface";
import * as State from "avi_state";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { PointerSample } from "kryon/tree_input";
import { TextAlign } from "kryon/text_align";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Image } from "kryon/tsx/image";

function ControlAt(x: float32, y: float32): s32 {
    if (y < float32(State.BandY) || y >= float32(State.BandY + State.BandH)) { return s32(-1); }
    if (x >= 0.0 && x < 42.0) { return s32(0); }
    if (x >= 42.0 && x < 84.0) { return s32(1); }
    if (x >= 84.0 && x < 134.0) { return s32(2); }
    if (x >= 134.0 && x < 176.0) { return s32(3); }
    return s32(-1);
}

function Control(session: Session, key: u64, which: s32, x: float32,
    width: float32, label: string, hovered: s32): void {
    const top = float32(State.BandY);
    const height = float32(State.BandH);
    const sunken = State.pressed === which && hovered === which;
    const upper = sunken ? State.dark : State.light;
    const lower = sunken ? State.light : State.dark;
    <Box session={session} props={{key: key,
        bounds: {x: x, y: top, width: width, height: height},
        fill: hovered === which ? State.active : State.face}}/>;
    <Box session={session} props={{key: key + u64(1),
        bounds: {x: x, y: top + height - 1.0, width: width, height: 1.0}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(2),
        bounds: {x: x + width - 1.0, y: top, width: 1.0, height: height}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(3),
        bounds: {x: x, y: top, width: width - 1.0, height: 1.0}, fill: upper}}/>;
    <Box session={session} props={{key: key + u64(4),
        bounds: {x: x, y: top, width: 1.0, height: height - 1.0}, fill: upper}}/>;
    <Text session={session} props={{key: key + u64(5),
        bounds: {x: x, y: top, width: width, height: height}, text: label, size: s32(12),
        align: TextAlign.TextAlignCenter, vertical_align: TextAlign.TextAlignCenter}}/>;
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const pointer = PointerSample(session);
    State.Prepare(session);
    const hovered = ControlAt(pointer.x, pointer.y);
    if (pointer.pressed) { State.SelectControl(hovered); }
    if (pointer.released) {
        if (State.pressed === hovered) { State.ActivateControl(session, hovered); }
        State.SelectControl(s32(-1));
    }
    State.Advance(session);
    <Box session={session} props={{key: u64(1), bounds: bounds, fill: State.face}}/>;
    <Text session={session} props={{key: u64(2),
        bounds: {x: 4.0, y: 0.0, width: 40.0, height: 12.0}, text: "File:", size: s32(13)}}/>;
    if (State.notice.count > s64(0)) {
        <Text session={session} props={{key: u64(3),
            bounds: {x: 41.0, y: 0.0, width: bounds.width - 42.0, height: 12.0},
            text: TextView(nativeSlice(State.notice)), size: s32(13)}}/>;
    } else {
        <Text session={session} props={{key: u64(4),
            bounds: {x: 41.0, y: 0.0, width: bounds.width - 42.0, height: 12.0},
            text: State.Path(), size: s32(13)}}/>;
    }
    Control(session, u64(10), s32(0), 0.0, 42.0, "File", hovered);
    Control(session, u64(20), s32(1), 42.0, 42.0, "Stop", hovered);
    Control(session, u64(30), s32(2), 84.0, 50.0, "Pause", hovered);
    Control(session, u64(40), s32(3), 134.0, 42.0, "Play", hovered);
    <Box session={session} props={{key: u64(50),
        bounds: {x: 0.0, y: float32(State.CanvasY),
            width: float32(State.WinW), height: float32(State.CanvasH)}, fill: State.face}}/>;
    if (State.frame_index >= s64(0) && State.texture.id !== u32(0)) {
        let left: s32 = s32(0);
        let top: s32 = s32(0);
        if (State.movie.width < State.WinW) { left = (State.WinW - State.movie.width) / s32(2); }
        if (State.movie.height < State.CanvasH) { top = (State.CanvasH - State.movie.height) / s32(2); }
        <Image session={session} props={{key: u64(60), texture: State.texture,
            bounds: {x: float32(left), y: float32(State.CanvasY + top),
                width: float32(State.movie.width), height: float32(State.movie.height)},
            alt_text: "AVI frame", tint: u32(4294967295), smooth: false}}/>;
    }
}

export function main(): s32 { return State.Run(Draw); }
