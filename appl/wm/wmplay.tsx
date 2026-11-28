import * as Surface from "kryon/host/surface";
import * as State from "wmplay_state";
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
    if (width < 200.0) { width = float32(State.WinW); }
    if (height < 64.0) { height = float32(State.WinH); }
    State.PollChooser();
    State.StepStream();
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: width, height: height}, fill: State.grey}}/>;
    <Box session={session} props={{key: u64(2),
        bounds: {x: 0.0, y: 0.0, width: width, height: 2.0}, fill: State.light}}/>;
    <Box session={session} props={{key: u64(3),
        bounds: {x: 0.0, y: 0.0, width: 2.0, height: height}, fill: State.light}}/>;
    <Box session={session} props={{key: u64(4),
        bounds: {x: 0.0, y: height - 2.0, width: width, height: 2.0}, fill: State.dark}}/>;
    <Box session={session} props={{key: u64(5),
        bounds: {x: width - 2.0, y: 0.0, width: 2.0, height: height}, fill: State.dark}}/>;
    if (State.state === State.StateError) {
        <Text session={session} props={{key: u64(10),
            bounds: {x: 10.0, y: 10.0, width: width - 20.0, height: 42.0},
            text: TextView(nativeSlice(State.err_msg)), size: s32(12)}}/>;
        if (Button({session: session, props: {key: u64(11),
            bounds: {x: width / 2.0 - 40.0, y: height - 32.0, width: 80.0, height: 22.0}, label: "OK"}})) {
            Surface.Close();
        }
    } else if (State.state === State.StatePlay) {
        <Text session={session} props={{key: u64(12),
            bounds: {x: 10.0, y: 12.0, width: width - 20.0, height: 28.0},
            text: TextView(nativeSlice(State.file_path)), size: s32(12),
            align: TextAlign.TextAlignCenter, vertical_align: TextAlign.TextAlignCenter}}/>;
        if (Button({session: session, props: {key: u64(13),
            bounds: {x: width / 2.0 - 40.0, y: height - 32.0, width: 80.0, height: 22.0}, label: "Stop"}})) {
            State.CloseStreams();
            Surface.Close();
        }
    } else {
        <Text session={session} props={{key: u64(14),
            bounds: {x: 10.0, y: 12.0, width: width - 20.0, height: 28.0},
            text: "Select an audio file (*.iaf, *.wav)", size: s32(12),
            align: TextAlign.TextAlignCenter, vertical_align: TextAlign.TextAlignCenter}}/>;
        if (Button({session: session, props: {key: u64(15),
            bounds: {x: width / 2.0 - 46.0, y: height - 32.0, width: 92.0, height: 22.0}, label: "Choose..."}})) {
            State.OpenChooser();
        }
    }
}

export function main(): s32 { return State.Run(Draw); }
