// Port of the shipped Date window. Subject to the Lucent Public License 1.02.
import * as Surface from "kryon/host/surface";
import * as GuestTime from "taijios_time";
import * as State from "date_state";
import { TextAlign } from "kryon/text_align";
import { Session } from "kryon/session";
import { TreeRootBounds } from "kryon/tree";
import { Text } from "kryon/tsx/text";

function Draw(frame: Surface.Frame): void {
    const session: Session = {slot: frame.slot, epoch: frame.epoch};
    <Text session={session} props={{key: u64(1), bounds: TreeRootBounds(session),
        text: State.Label(), size: s32(14), align: TextAlign.TextAlignCenter,
        vertical_align: TextAlign.TextAlignCenter}}/>;
}

export function main(): s32 {
    GuestTime.LoadZone();
    return Surface.Run({title: "Date", width: s32(176), height: s32(26)}, Draw, s32(1000));
}
