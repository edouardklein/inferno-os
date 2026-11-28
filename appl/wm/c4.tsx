import * as Surface from "kryon/host/surface";
import * as State from "c4_state";
import { Session } from "kryon/session";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";
import { TextField } from "kryon/tsx/text_field";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const input = State.Prepare(session);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.Height)},
        fill: State.grey}}/>;
    if (Button({session: session, props: {key: u64(10),
        bounds: {x: 2.0, y: 3.0, width: 60.0, height: 20.0}, label: "Black"}})) {
        State.ToggleMenu(s32(0));
    }
    if (Button({session: session, props: {key: u64(11),
        bounds: {x: 338.0, y: 3.0, width: 60.0, height: 20.0}, label: "White"}})) {
        State.ToggleMenu(s32(1));
    }
    if (State.menu_open >= s32(0)) {
        const left: float32 = State.menu_open === s32(0) ? 2.0 : 338.0;
        if (Button({session: session, props: {key: u64(40),
            bounds: {x: left, y: 25.0, width: 60.0, height: 20.0}, label: "Human"}})) {
            State.SetPlayer(false);
        }
        if (Button({session: session, props: {key: u64(41),
            bounds: {x: left, y: 47.0, width: 60.0, height: 20.0}, label: "Machine"}})) {
            State.SetPlayer(true);
        }
    }
    <Text session={session} props={{key: u64(50),
        bounds: {x: 2.0, y: 28.0, width: 84.0, height: 20.0}, text: "Black level", size: s32(12)}}/>;
    const black = TextField({session: session, state: nativeRef(State.black_level),
        props: {key: u64(20), focus_id: s32(20),
            bounds: {x: 88.0, y: 26.0, width: 64.0, height: 22.0}, max_bytes: s32(15), input: input}});
    if (black.committed) { State.CommitLevel(s32(0)); }
    <Text session={session} props={{key: u64(51),
        bounds: {x: 196.0, y: 28.0, width: 84.0, height: 20.0}, text: "White level", size: s32(12)}}/>;
    const white = TextField({session: session, state: nativeRef(State.white_level),
        props: {key: u64(22), focus_id: s32(22),
            bounds: {x: 282.0, y: 26.0, width: 64.0, height: 22.0}, max_bytes: s32(15), input: input}});
    if (white.committed) { State.CommitLevel(s32(1)); }
    if (State.message.count > s64(0)) {
        <Text session={session} props={{key: u64(30),
            bounds: {x: 2.0, y: 52.0, width: 396.0, height: 24.0},
            text: TextView(nativeSlice(State.message)), size: s32(12)}}/>;
    }
    State.DrawBoard(session);
}

export function main(): s32 { return State.Run(Draw); }
