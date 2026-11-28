import * as Surface from "kryon/host/surface";
import * as State from "reversi_state";
import * as Game from "reversi_model";
import { Session } from "kryon/session";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextField } from "kryon/tsx/text_field";
import { Shape, Circle } from "kryon/tsx/shape";

function Players(session: Session): void {
    if (Button({session: session, props: {key: u64(10),
        bounds: {x: 2.0, y: 3.0, width: 60.0, height: 20.0}, label: "Black"}})) {
        State.TogglePlayer(Game.Black);
    }
    if (Button({session: session, props: {key: u64(12),
        bounds: {x: 150.0, y: 3.0, width: 100.0, height: 20.0}, label: "last move"}})) {
        State.Replay();
    }
    if (Button({session: session, props: {key: u64(11),
        bounds: {x: 338.0, y: 3.0, width: 60.0, height: 20.0}, label: "White"}})) {
        State.TogglePlayer(Game.White);
    }
    if (State.menu_open >= s32(0)) {
        const left: float32 = State.menu_open === s32(0) ? 2.0 : 338.0;
        if (Button({session: session, props: {key: u64(40),
            bounds: {x: left, y: 25.0, width: 60.0, height: 20.0}, label: "Human"}})) {
            State.ChoosePlayer(Game.Human);
        }
        if (Button({session: session, props: {key: u64(41),
            bounds: {x: left, y: 47.0, width: 60.0, height: 20.0}, label: "Machine"}})) {
            State.ChoosePlayer(Game.Machine);
        }
    }
}

function Board(session: Session): void {
    <Box session={session} props={{key: u64(2),
        bounds: {x: 0.0, y: float32(State.BoardTop),
            width: float32(State.Width), height: float32(State.Height - State.BoardTop)}, fill: State.green}}/>;
    for (let column = s32(1); column < Game.SZB; column += s32(1)) {
        const x = float32(column * s32(State.CellW));
        <Shape session={session} props={{key: u64(s32(60) + column),
            start: {x: x, y: float32(State.BoardTop)},
            end: {x: x, y: float32(s32(State.BoardTop) + s32(State.CellH) * s32(Game.SZB))},
            thickness: 1.0, color: State.black}}/>;
    }
    for (let row = s32(1); row < Game.SZB; row += s32(1)) {
        const y = float32(s32(State.BoardTop) + row * s32(State.CellH));
        <Shape session={session} props={{key: u64(s32(70) + row),
            start: {x: 0.0, y: y}, end: {x: float32(s32(State.CellW) * s32(Game.SZB)), y: y},
            thickness: 1.0, color: State.black}}/>;
    }
    for (let column = s32(1); column <= Game.SZB; column += s32(1)) {
        for (let row = s32(1); row <= Game.SZB; row += s32(1)) {
            const piece = State.display_brd[Game.Cell(column, row)];
            if (piece !== Game.Black && piece !== Game.White) { continue; }
            const x = float32((column - s32(1)) * s32(State.CellW) + s32(State.CellW) / s32(2));
            const y = float32(s32(State.BoardTop) + (row - s32(1)) * s32(State.CellH) + s32(State.CellH) / s32(2));
            <Circle session={session} props={{key: u64(s32(100) + column * s32(Game.SZF) + row),
                center: {x: x, y: y}, radius: float32(State.PieceRadius),
                fill: piece === Game.Black ? State.black : State.white}}/>;
        }
    }
}

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const input = State.Prepare(session, nativeSlice(State.typed_bytes));
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.Height)}, fill: State.grey}}/>;
    Players(session);
    <Text session={session} props={{key: u64(50),
        bounds: {x: 2.0, y: 28.0, width: 84.0, height: 20.0}, text: "Black level", size: s32(12)}}/>;
    const black = TextField({session: session, state: nativeRef(State.black_level),
        props: {key: u64(20), focus_id: s32(20), bounds: {x: 88.0, y: 26.0, width: 64.0, height: 22.0},
            max_bytes: s32(15), input: input}});
    if (black.committed) { State.CommitSkill(Game.Black); }
    <Text session={session} props={{key: u64(51),
        bounds: {x: 196.0, y: 28.0, width: 84.0, height: 20.0}, text: "White level", size: s32(12)}}/>;
    const white = TextField({session: session, state: nativeRef(State.white_level),
        props: {key: u64(22), focus_id: s32(22), bounds: {x: 282.0, y: 26.0, width: 64.0, height: 22.0},
            max_bytes: s32(15), input: input}});
    if (white.committed) { State.CommitSkill(Game.White); }
    if (State.message.count > s64(0)) {
        <Text session={session} props={{key: u64(30),
            bounds: {x: 2.0, y: 52.0, width: 396.0, height: 24.0}, text: State.Message(), size: s32(12)}}/>;
    }
    Board(session);
}

export function main(): s32 { return State.Run(Draw); }
