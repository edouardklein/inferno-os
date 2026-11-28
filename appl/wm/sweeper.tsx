import * as Surface from "kryon/host/surface";
import * as State from "sweeper_state";
import * as Game from "sweeper_model";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { PointerSample } from "kryon/tree_input";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";

function Bevel(session: Session, key: u64, x: float32, y: float32,
    width: float32, height: float32, sunken: boolean): void {
    const upper = sunken ? State.dark : State.light;
    const lower = sunken ? State.light : State.dark;
    <Box session={session} props={{key: key, bounds: {x: x, y: y, width: width, height: 1.0}, fill: upper}}/>;
    <Box session={session} props={{key: key + u64(1), bounds: {x: x, y: y, width: 1.0, height: height}, fill: upper}}/>;
    <Box session={session} props={{key: key + u64(2), bounds: {x: x, y: y + height - 1.0, width: width, height: 1.0}, fill: lower}}/>;
    <Box session={session} props={{key: key + u64(3), bounds: {x: x + width - 1.0, y: y, width: 1.0, height: height}, fill: lower}}/>;
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    State.Pointer(session);
    const pointer = PointerSample(session);
    const hovered = State.menu_posted ? s32(-1) : State.SquareAt(pointer.x, pointer.y);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.Height)}, fill: State.face}}/>;
    if (State.menu_posted) {
        <Box session={session} props={{key: u64(2), bounds: {x: 0.0, y: 0.0,
            width: float32(State.MenuButtonWidth), height: float32(State.MenuButtonHeight)}, fill: State.posted}}/>;
    }
    <Text session={session} props={{key: u64(3),
        bounds: {x: 6.0, y: 0.0, width: 60.0, height: float32(State.MenuButtonHeight)},
        text: "Options", size: s32(12)}}/>;
    <Text session={session} props={{key: u64(4),
        bounds: {x: 70.0, y: 0.0, width: 142.0, height: float32(State.MenuButtonHeight)},
        text: State.Label(), size: s32(12), align: TextAlign.TextAlignEnd}}/>;
    for (let row = s32(1); row <= Game.Size; row += s32(1)) {
        for (let column = s32(1); column <= Game.Size; column += s32(1)) {
            const index = Game.At(row, column);
            const square = State.game.squares[index];
            const left = float32((column - s32(1)) * State.SquareWidth);
            const top = float32(State.GridTop + (row - s32(1)) * State.SquareHeight);
            const width = float32(State.SquareWidth);
            const height = float32(State.SquareHeight);
            const key = u64(s32(16) + index * s32(8));
            const sunken = State.pressed === index && hovered === index;
            <Box session={session} props={{key: key, bounds: {x: left, y: top, width: width, height: height},
                fill: State.FaceColor(square, hovered === index)}}/>;
            Bevel(session, key + u64(1), left, top, width, height, sunken);
            if (square.text !== u8(32)) {
                <Text session={session} props={{key: key + u64(5),
                    bounds: {x: left, y: top, width: width, height: height},
                    text: State.Character(square.text), size: s32(12),
                    align: TextAlign.TextAlignCenter, vertical_align: TextAlign.TextAlignCenter}}/>;
            }
        }
    }
    if (State.menu_posted) {
        const itemHovered = State.Inside(pointer.x, pointer.y, s32(0), State.MenuTop, State.MenuWidth, State.MenuHeight);
        <Box session={session} props={{key: u64(2000), bounds: {x: 0.0, y: float32(State.MenuTop),
            width: float32(State.MenuWidth), height: float32(State.MenuHeight)}, fill: itemHovered ? State.active : State.face}}/>;
        Bevel(session, u64(2001), 0.0, float32(State.MenuTop), float32(State.MenuWidth), float32(State.MenuHeight), false);
        <Text session={session} props={{key: u64(2005),
            bounds: {x: 8.0, y: float32(State.MenuTop), width: 58.0, height: float32(State.MenuHeight)},
            text: "restart", size: s32(12)}}/>;
    }
}

export function main(): s32 { return State.Run(Draw); }
