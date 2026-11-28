import * as Surface from "kryon/host/surface";
import * as State from "collide_state";
import { Session } from "kryon/session";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    State.DrawScene(session);
    <Box session={session} props={{key: u64(2),
        bounds: {x: 0.0, y: 0.0, width: float32(State.Width), height: float32(State.BarH)},
        fill: State.grey}}/>;
    if (Button({session: session, props: {key: u64(10),
        bounds: {x: 4.0, y: 2.0, width: 80.0, height: 20.0}, label: "zoomin"}})) {
        State.Zoom(s32(1));
    }
    if (Button({session: session, props: {key: u64(11),
        bounds: {x: 216.0, y: 2.0, width: 80.0, height: 20.0}, label: "stop"}})) {
        State.Zoom(s32(0));
    }
    if (Button({session: session, props: {key: u64(12),
        bounds: {x: 428.0, y: 2.0, width: 80.0, height: 20.0}, label: "zoomout"}})) {
        State.Zoom(s32(-1));
    }
    if (Button({session: session, props: {key: u64(13),
        bounds: {x: 4.0, y: 26.0, width: 80.0, height: 20.0}, label: "slow"}})) {
        State.ChangeSpeed(s32(-1));
    }
    if (Button({session: session, props: {key: u64(14),
        bounds: {x: 216.0, y: 26.0, width: 80.0, height: 20.0}, label: "objects"}})) {
        State.AddObjects();
    }
    if (Button({session: session, props: {key: u64(15),
        bounds: {x: 428.0, y: 26.0, width: 80.0, height: 20.0}, label: "fast"}})) {
        State.ChangeSpeed(s32(1));
    }
}

export function main(): s32 { return State.Run(Draw); }
