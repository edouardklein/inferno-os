import * as Surface from "kryon/host/surface";
import * as State from "vt_state";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { TextAlign } from "kryon/text_align";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    let width = bounds.width;
    let height = bounds.height;
    if (width < 200.0) { width = float32(State.InitW); }
    if (height < 120.0) { height = float32(State.InitH); }
    State.Prepare(session, width, height);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: width, height: height}, fill: State.grey}}/>;
    if (Button({session: session, props: {key: u64(10),
        bounds: {x: 4.0, y: 3.0, width: 76.0, height: 22.0},
        label: State.raw_mode ? "Raw: ON" : "Raw: OFF"}})) { State.ToggleRaw(); }
    if (Button({session: session, props: {key: u64(11),
        bounds: {x: 84.0, y: 3.0, width: 82.0, height: 22.0},
        label: State.echo_mode ? "Echo: ON" : "Echo: OFF"}})) { State.ToggleEcho(); }
    if (Button({session: session, props: {key: u64(12),
        bounds: {x: 170.0, y: 3.0, width: 102.0, height: 22.0},
        label: State.reverse_mode ? "Reverse: ON" : "Reverse: OFF"}})) { State.ToggleReverse(); }
    if (Button({session: session, props: {key: u64(13),
        bounds: {x: 276.0, y: 3.0, width: 56.0, height: 22.0},
        label: "Clear"}})) { State.Clear(); }
    <Text session={session} props={{key: u64(14),
        bounds: {x: width - 92.0, y: 3.0, width: 86.0, height: 22.0},
        text: State.Dimensions(), size: s32(12),
        align: TextAlign.TextAlignEnd, vertical_align: TextAlign.TextAlignCenter}}/>;
    State.DrawTerminal(session);
}

export function main(): s32 {
    return State.Run(Draw);
}
