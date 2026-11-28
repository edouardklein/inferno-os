import * as Surface from "kryon/host/surface";
import * as State from "stopwatch_state";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const width = TreeRootBounds(session).width - 24.0;
    const column = (width - 16.0) / 3.0;
    if (Button({session: session, props: {key: u64(1),
        bounds: {x: 12.0, y: 12.0, width: column, height: 34.0}, label: "Start"}})) {
        State.Start();
    }
    if (Button({session: session, props: {key: u64(2),
        bounds: {x: 20.0 + column, y: 12.0, width: column, height: 34.0}, label: "Stop"}})) {
        State.Stop();
    }
    if (Button({session: session, props: {key: u64(3),
        bounds: {x: 28.0 + column * 2.0, y: 12.0, width: column, height: 34.0}, label: "Reset"}})) {
        State.Reset();
    }
    const current = State.Current();
    <Text session={session} props={{key: u64(4),
        bounds: {x: 12.0, y: 53.0, width: width, height: 32.0},
        text: State.Label(current), size: s32(24)}}/>;
    for (let i: s32 = s32(0); i < s32(3); i += s32(1)) {
        const row = 94.0 + float32(i) * 36.0;
        let name = "Time1";
        if (i === s32(1)) { name = "Time2"; }
        if (i === s32(2)) { name = "Time3"; }
        if (Button({session: session, props: {key: u64(s32(5) + i),
            bounds: {x: 12.0, y: row, width: column, height: 30.0}, label: name}})) {
            State.Lap(i, current);
        }
        <Text session={session} props={{key: u64(s32(8) + i),
            bounds: {x: 24.0 + column, y: row, width: width - column - 12.0, height: 30.0},
            text: State.LapLabel(i), size: s32(16)}}/>;
    }
}

export function main(): s32 {
    return Surface.Run({title: "StopWatch", width: s32(272), height: s32(210)}, Draw, s32(250));
}
