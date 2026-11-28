import * as Surface from "kryon/host/surface";
import * as State from "rt_state";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { TextAlign } from "kryon/text_align";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";
import { TextField } from "kryon/tsx/text_field";
import { TextArea } from "kryon/tsx/text_area";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    let width = bounds.width;
    let height = bounds.height;
    if (width < 520.0) { width = float32(660); }
    if (height < 320.0) { height = float32(500); }
    State.PollChooser();
    const input = State.FrameInput(session);
    <Box session={session} props={{key: u64(1),
        bounds: {x: 0.0, y: 0.0, width: width, height: height}, fill: State.grey}}/>;
    if (Button({session: session, props: {key: u64(10),
        bounds: {x: 6.0, y: 4.0, width: 72.0, height: 22.0}, label: "Load..."}})) {
        State.OpenChooser(s32(1));
    }
    if (Button({session: session, props: {key: u64(11),
        bounds: {x: 82.0, y: 4.0, width: 88.0, height: 22.0}, label: "Save Flags"}})) {
        State.SaveDisHeader();
    }
    if (Button({session: session, props: {key: u64(12),
        bounds: {x: 174.0, y: 4.0, width: 84.0, height: 22.0}, label: "Save .s..."}})) {
        State.OpenChooser(s32(2));
    }
    if (Button({session: session, props: {key: u64(13),
        bounds: {x: 262.0, y: 4.0, width: 64.0, height: 22.0}, label: "Reload"}})) {
        State.Reload();
    }
    <Text session={session} props={{key: u64(14),
        bounds: {x: 334.0, y: 4.0, width: width - 340.0, height: 22.0},
        text: TextView(nativeSlice(State.status_text)), size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    <Box session={session} props={{key: u64(20),
        bounds: {x: 6.0, y: 30.0, width: width - 12.0, height: 56.0}, fill: State.panel_bg}}/>;
    <Box session={session} props={{key: u64(21),
        bounds: {x: 6.0, y: 85.0, width: width - 12.0, height: 1.0}, fill: State.dark}}/>;
    if (Button({session: session, props: {key: u64(22),
        bounds: {x: 10.0, y: 34.0, width: 128.0, height: 22.0},
        label: State.FlagLabel(s32(0))}})) { State.ToggleFlag(s32(0)); }
    if (Button({session: session, props: {key: u64(23),
        bounds: {x: 142.0, y: 34.0, width: 128.0, height: 22.0},
        label: State.FlagLabel(s32(1))}})) { State.ToggleFlag(s32(1)); }
    if (Button({session: session, props: {key: u64(24),
        bounds: {x: 274.0, y: 34.0, width: 102.0, height: 22.0},
        label: State.FlagLabel(s32(2))}})) { State.ToggleFlag(s32(2)); }
    if (Button({session: session, props: {key: u64(25),
        bounds: {x: 380.0, y: 34.0, width: 96.0, height: 22.0},
        label: State.FlagLabel(s32(3))}})) { State.ToggleFlag(s32(3)); }
    <Text session={session} props={{key: u64(26),
        bounds: {x: 484.0, y: 34.0, width: 48.0, height: 22.0},
        text: "Stack:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
    const stack = TextField({session: session, state: nativeRef(State.ss_field),
        props: {key: u64(27), focus_id: s32(27),
            bounds: {x: 534.0, y: 34.0, width: width - 546.0, height: 22.0},
            max_bytes: s32(20), input: input.field}});
    if (stack.committed) { State.SaveDisHeader(); }
    <Text session={session} props={{key: u64(28),
        bounds: {x: 10.0, y: 60.0, width: width - 20.0, height: 20.0},
        text: TextView(nativeSlice(State.info_line)), size: s32(11), vertical_align: TextAlign.TextAlignCenter}}/>;
    const area = TextArea({session: session, props: {
        key: u64(40), focus_id: s32(40),
        bounds: {x: 6.0, y: 92.0, width: width - 12.0, height: height - 98.0},
        value: TextView(nativeSlice(State.dis_text)), cursor: State.ta_cursor, anchor: State.ta_anchor,
        scroll_y: State.ta_scroll_y, focused: State.ta_focused, selecting: State.ta_selecting,
        preferred_x: State.ta_pref_x, preferred_x_valid: State.ta_pref_x_valid,
        max_bytes: s32(4194304), wrap: false, input: input.area}});
    State.ApplyArea(area);
}

export function main(): s32 {
    return State.Run(Draw);
}
