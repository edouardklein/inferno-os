import * as Surface from "kryon/host/surface";
import * as State from "polyhedra_state";
import { Session } from "kryon/session";
import { PointerFrame, PointerSample } from "kryon/tree_input";
import { TreeRootBounds } from "kryon/tree";
import { TextAlign } from "kryon/text_align";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";

function Bevel(session: Session, key: u64, control: State.Control, sunken: boolean): void {
    const upper = sunken ? State.dark : State.light;
    const lower = sunken ? State.light : State.dark;
    const x = float32(control.x);
    const y = float32(control.y);
    const width = float32(control.width);
    const height = float32(control.height);
    <Box session={session} props={{key: key,
        bounds: {x: x, y: y + height - 1.0, width: width, height: 1.0}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(1),
        bounds: {x: x + width - 1.0, y: y, width: 1.0, height: height}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(2),
        bounds: {x: x, y: y, width: width - 1.0, height: 1.0}, fill: upper}}/>;
    <Box session={session} props={{key: key + u64(3),
        bounds: {x: x, y: y, width: 1.0, height: height - 1.0}, fill: upper}}/>;
}

function Control(session: Session, index: s32, pointer: PointerFrame): void {
    const control = State.Layout(index);
    const key = u64(s32(100) + index * s32(10));
    const over = State.Inside(pointer.x, pointer.y, control.x, control.y, control.width, control.height);
    if (control.check) {
        const check: State.Control = {x: control.x + s32(3), y: control.y + s32(3),
            width: s32(12), height: s32(12), label: "", check: false};
        <Box session={session} props={{key: key,
            bounds: {x: float32(check.x), y: float32(check.y), width: 12.0, height: 12.0},
            fill: over ? State.pressed_face : State.grey}}/>;
        Bevel(session, key + u64(1), check, true);
        if (State.Checked(index)) {
            <Text session={session} props={{key: key + u64(5),
                bounds: {x: float32(check.x), y: float32(check.y), width: 12.0, height: 12.0},
                text: "✔", size: s32(11), align: TextAlign.TextAlignCenter,
                vertical_align: TextAlign.TextAlignCenter}}/>;
        }
        <Text session={session} props={{key: key + u64(6),
            bounds: {x: float32(control.x + s32(20)), y: float32(control.y),
                width: float32(control.width - s32(20)), height: float32(control.height)},
            text: control.label, size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        return;
    }
    <Box session={session} props={{key: key,
        bounds: {x: float32(control.x), y: float32(control.y),
            width: float32(control.width), height: float32(control.height)},
        fill: over ? State.pressed_face : State.grey}}/>;
    Bevel(session, key + u64(1), control, State.held === index && over);
    <Text session={session} props={{key: key + u64(6),
        bounds: {x: float32(control.x), y: float32(control.y),
            width: float32(control.width), height: float32(control.height)},
        text: control.label, size: s32(12), align: TextAlign.TextAlignCenter,
        vertical_align: TextAlign.TextAlignCenter}}/>;
}

function Menu(session: Session, pointer: PointerFrame): void {
    const left = State.MenuLeft();
    const top = State.MenuTop();
    const rows = State.Count() < State.MenuRows ? State.Count() : s32(State.MenuRows);
    const frame: State.Control = {x: left - s32(3), y: top - s32(3),
        width: State.MenuWidth() + s32(6), height: rows * s32(State.MenuRow) + s32(6),
        label: "", check: false};
    <Box session={session} props={{key: u64(3000),
        bounds: {x: float32(frame.x), y: float32(frame.y),
            width: float32(frame.width), height: float32(frame.height)}, fill: State.grey}}/>;
    Bevel(session, u64(3001), frame, false);
    for (let row = s32(0); row < rows; row += s32(1)) {
        const y = top + row * s32(State.MenuRow);
        if (State.Inside(pointer.x, pointer.y, left, y, State.MenuWidth(), s32(State.MenuRow))) {
            <Box session={session} props={{key: u64(s32(3010) + row * s32(4)),
                bounds: {x: float32(left), y: float32(y),
                    width: float32(State.MenuWidth()), height: float32(State.MenuRow)}, fill: State.pressed_face}}/>;
        }
        <Text session={session} props={{key: u64(s32(3011) + row * s32(4)),
            bounds: {x: float32(left + s32(4)), y: float32(y),
                width: float32(State.MenuWidth() - s32(8)), height: float32(State.MenuRow)},
            text: State.MenuText(s64(State.menu_offset + row)), size: s32(12),
            vertical_align: TextAlign.TextAlignCenter}}/>;
    }
}

function Canvas(session: Session): void {
    <Box session={session} props={{key: u64(3),
        bounds: {x: float32(State.PanelLeft), y: float32(State.PanelTop),
            width: float32(State.canvas.width), height: float32(State.canvas.height)},
        fill: {r: u8(0), g: u8(0), b: u8(0), a: u8(255)}}}/>;
    let key = u64(10000);
    for (let y = s32(0); y < State.canvas.height; y += s32(1)) {
        for (let index = s64(0); index < State.RunCount(y); index += s64(1)) {
            const run = State.CanvasRun(y, index);
            if (run.color === u32(0)) { continue; }
            <Box session={session} props={{key: key,
                bounds: {x: float32(s32(State.PanelLeft) + run.start), y: float32(s32(State.PanelTop) + y),
                    width: float32(run.end - run.start), height: 1.0},
                fill: {r: u8(run.color >> u32(16)), g: u8(run.color >> u32(8)),
                    b: u8(run.color), a: u8(255)}}}/>;
            key += u64(1);
        }
    }
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    State.PrepareFrame(session);
    const pointer = PointerSample(session);
    <Box session={session} props={{key: u64(1), bounds: TreeRootBounds(session), fill: State.grey}}/>;
    for (let index = s32(0); index < State.Controls; index += s32(1)) { Control(session, index, pointer); }
    <Text session={session} props={{key: u64(2),
        bounds: {x: 0.0, y: 58.0, width: float32(State.Width), height: 14.0},
        text: State.Title(), size: s32(12), align: TextAlign.TextAlignCenter,
        vertical_align: TextAlign.TextAlignCenter}}/>;
    Canvas(session);
    if (State.menu_open) { Menu(session, pointer); }
}

export function main(): s32 { return State.Run(Draw); }
