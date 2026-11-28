import * as Surface from "kryon/host/surface";
import * as State from "counter_state";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const width = TreeRootBounds(session).width - 24.0;
    const column = (width - 16.0) / 3.0;
    if (Button({session: session, props: {key: u64(1),
        bounds: {x: 12.0, y: 64.0, width: column, height: 34.0}, label: "Decrease"}})) {
        State.Decrease();
    }
    if (Button({session: session, props: {key: u64(2),
        bounds: {x: 20.0 + column, y: 64.0, width: column, height: 34.0}, label: "Reset"}})) {
        State.Reset();
    }
    if (Button({session: session, props: {key: u64(3),
        bounds: {x: 28.0 + column * 2.0, y: 64.0, width: column, height: 34.0}, label: "Increase"}})) {
        State.Increase();
    }
    <Text session={session} props={{key: u64(4),
        bounds: {x: 12.0, y: 10.0, width: width, height: 46.0},
        text: State.Label(), size: s32(32)}}/>;
}

export function main(): s32 {
    return Surface.Run({title: "Counter", width: s32(300), height: s32(110)}, Draw, s32(250));
}
