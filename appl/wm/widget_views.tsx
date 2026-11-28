// Public TSX widget boundary for applications whose layout and state are still
// native. New screens compose these components directly, as view.tsx does.
import * as NativeBox from "kryon/box";
import * as NativeButton from "kryon/button";
import * as NativeText from "kryon/text";
import * as NativeField from "kryon/text_field";
import * as NativeArea from "kryon/text_area";
import * as NativeImage from "kryon/image";
import * as NativeShape from "kryon/shape";
import * as NativeScroll from "kryon/scroll";
import { Session } from "kryon/session";
import { TreePushScope } from "kryon/tree";
import { Box } from "kryon/tsx/box";
import { Button } from "kryon/tsx/button";
import { Text } from "kryon/tsx/text";
import { ControlledTextField, TextField } from "kryon/tsx/text_field";
import { TextArea } from "kryon/tsx/text_area";
import { Image } from "kryon/tsx/image";
import { Shape, Circle, Ring, Triangle } from "kryon/tsx/shape";
import { Scroll } from "kryon/tsx/scroll";

export function DrawBox(session: Session, props: NativeBox.Props): s32 {
    return Box({session: session, props: props});
}

export function DrawButton(session: Session, props: NativeButton.Props): s32 {
    return s32(Button({session: session, props: props}));
}

export function DrawText(session: Session, props: NativeText.Props): void {
    <Text session={session} props={props}/>;
}

export function DrawField(session: Session, props: NativeField.Props): NativeField.Result {
    return ControlledTextField({session: session, props: props});
}

export function BindField(session: Session, state: NativeRef<NativeField.State>, props: NativeField.Props): NativeField.BindingResult {
    return TextField({session: session, state: state, props: props});
}

export function DrawArea(session: Session, props: NativeArea.Props): NativeArea.Result {
    return TextArea({session: session, props: props});
}

export function DrawImage(session: Session, props: NativeImage.Props): void {
    <Image session={session} props={props}/>;
}

export function DrawShape(session: Session, props: NativeShape.Props): s32 {
    return Shape({session: session, props: props});
}

export function DrawCircle(session: Session, props: NativeShape.CircleProps): s32 {
    return Circle({session: session, props: props});
}

export function DrawRing(session: Session, props: NativeShape.RingProps): s32 {
    return Ring({session: session, props: props});
}

export function DrawTriangle(session: Session, props: NativeShape.TriangleProps): s32 {
    return Triangle({session: session, props: props});
}

export function DrawScroll(session: Session, props: NativeScroll.Props): NativeScroll.ScrollResult {
    const result = Scroll({session: session, props: props,
        children: (view: NativeScroll.ScrollResult): void => {}});
    // Native callers position their children after reading the result, then
    // call End themselves. Re-enter the same submitted node after the TSX
    // component closes its callback scope; retain its viewport and child clip.
    if (result.opened) { result.opened = TreePushScope(session, result.node); }
    return result;
}
