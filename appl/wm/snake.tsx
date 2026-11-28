import * as Surface from "kryon/host/surface";
import * as State from "snake_state";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    State.Prepare(session);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.Height)},
        fill: State.grey}}/>;
    if (State.table.ready) {
        <Text session={session} props={{key: u64(2),
            bounds: {x: 3.0, y: 0.0, width: 130.0, height: float32(State.HeaderHeight)},
            text: TextView(nativeSlice(State.high_label)), size: s32(12)}}/>;
    }
    <Text session={session} props={{key: u64(3),
        bounds: {x: 137.0, y: 0.0, width: 134.0, height: float32(State.HeaderHeight)},
        text: TextView(nativeSlice(State.score_label)), size: s32(12), align: TextAlign.TextAlignEnd}}/>;
    State.DrawBoard(session);
}

export function main(): s32 { return State.Run(Draw); }
