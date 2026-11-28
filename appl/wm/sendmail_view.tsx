import * as Surface from "kryon/host/surface";
import * as State from "sendmail_state";
import { Session } from "kryon/session";
import { TextAlign } from "kryon/text_align";
import { TreeRootBounds } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Text } from "kryon/tsx/text";
import { Button } from "kryon/tsx/button";
import { TextField } from "kryon/tsx/text_field";
import { TextArea } from "kryon/tsx/text_area";

function Action(session: Session, key: s32, x: float32, y: float32, width: float32, label: string): void {
    if (Button({session: session, props: {key: u64(key),
        bounds: {x: x, y: y, width: width, height: 22.0}, label: label}})) { State.Command(key); }
}
function Label(session: Session, key: s32, y: float32, label: string): void {
    <Text session={session} props={{key: u64(key), bounds: {x: 6.0, y: y, width: 70.0, height: 22.0},
        text: label, size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
}
function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    const bounds = TreeRootBounds(session);
    const w: float32 = bounds.width < 380.0 ? float32(State.WinW) : bounds.width;
    const h: float32 = bounds.height < 260.0 ? float32(State.WinH) : bounds.height;
    const input = State.Prepare(session, nativeSlice(State.typed_bytes));
    <Box session={session} props={{key: u64(1), bounds: {x: 0.0, y: 0.0, width: w, height: h}, fill: State.grey}}/>;
    Action(session, s32(10), 6.0, 4.0, 82.0, State.srv_fd >= s32(0) ? "Disconnect" : "Connect");
    Action(session, s32(11), 92.0, 4.0, 56.0, "Send");
    Action(session, s32(12), 152.0, 4.0, 56.0, "No CC");
    Action(session, s32(13), 212.0, 4.0, 52.0, "New");
    Action(session, s32(14), 268.0, 4.0, 56.0, "Save");
    <Text session={session} props={{key: u64(15), bounds: {x: 6.0, y: 28.0, width: w - 12.0, height: 18.0},
        text: TextView(nativeSlice(State.status_text)), size: s32(12)}}/>;
    let y: float32 = 48.0;
    if (State.show_connect) {
        <Box session={session} props={{key: u64(20), bounds: {x: 6.0, y: y, width: w - 12.0, height: 62.0}, fill: State.panel_bg}}/>;
        <Box session={session} props={{key: u64(21), bounds: {x: 6.0, y: y + 61.0, width: w - 12.0, height: 1.0}, fill: State.dark}}/>;
        <Text session={session} props={{key: u64(22), bounds: {x: 12.0, y: y + 6.0, width: 86.0, height: 22.0},
            text: "Mail Server:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const host = TextField({session: session, state: nativeRef(State.host_field), props: {key: u64(23), focus_id: s32(23),
            bounds: {x: 100.0, y: y + 6.0, width: w - 210.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (host.committed) { State.Command(s32(26)); }
        <Text session={session} props={{key: u64(24), bounds: {x: 12.0, y: y + 32.0, width: 86.0, height: 22.0},
            text: "User Name:", size: s32(12), vertical_align: TextAlign.TextAlignCenter}}/>;
        const user = TextField({session: session, state: nativeRef(State.user_field), props: {key: u64(25), focus_id: s32(25),
            bounds: {x: 100.0, y: y + 32.0, width: w - 210.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
        if (user.committed) { State.Command(s32(26)); }
        Action(session, s32(26), w - 102.0, y + 6.0, 88.0, "Dial");
        Action(session, s32(27), w - 102.0, y + 32.0, 88.0, "Cancel");
        y = y + 66.0;
    }
    Label(session, s32(30), y, "Mail To:");
    TextField({session: session, state: nativeRef(State.to_field), props: {key: u64(31), focus_id: s32(31),
        bounds: {x: 78.0, y: y, width: w - 84.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
    y = y + 26.0;
    Label(session, s32(32), y, "Mail CC:");
    TextField({session: session, state: nativeRef(State.cc_field), props: {key: u64(33), focus_id: s32(33),
        bounds: {x: 78.0, y: y, width: w - 84.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
    y = y + 26.0;
    Label(session, s32(34), y, "Subject:");
    TextField({session: session, state: nativeRef(State.subj_field), props: {key: u64(35), focus_id: s32(35),
        bounds: {x: 78.0, y: y, width: w - 84.0, height: 22.0}, max_bytes: s32(250), input: input.field}});
    y = y + 28.0;
    const result = TextArea({session: session, props: {key: u64(40), focus_id: s32(40),
        bounds: {x: 6.0, y: y, width: w - 12.0, height: h - y - 6.0},
        value: TextView(nativeSlice(State.body)), cursor: State.ta_cursor, anchor: State.ta_anchor,
        scroll_y: State.ta_scroll_y, focused: State.ta_focused, selecting: State.ta_selecting,
        preferred_x: State.ta_pref_x, preferred_x_valid: State.ta_pref_x_valid,
        max_bytes: s32(State.MaxBody), wrap: true, input: input.area}});
    State.CommitBody(result);
}
export function main(): s32 { return State.Run(Draw); }
