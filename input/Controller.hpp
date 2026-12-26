#pragma once
#import <GameController/GameController.h>
struct Controller {
    bool wasDown = false;
    bool pressed() {
        bool down = false;
        for (GCController *pad in GCController.controllers)
            down |= pad.extendedGamepad.buttonA.isPressed;
        bool rising = down && !wasDown;
        wasDown = down;
        return rising;
    }
};
