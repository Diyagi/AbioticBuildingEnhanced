local config = {}

config.gridSnap = {
    general = {
        keybinds = {
            toggleSnap = Key.NUM_FIVE,
            toggleRotation = Key.END,
        }
    },

    gridHelper = {
        keybinds = {
            trigger = Key.HOME
        }
    },

    grid = {
        defaultSize = 3,
        defaultAngle = 0,

        step = {
            smallMod = 0.1,
            normal = 1,
            bigMod = 10,
        },

        keybinds = {
            resetAngle = Key.NUM_EIGHT,
            resetSize = Key.INS,
            reset = Key.NUM_TWO,
            smallMod = ModifierKey.ALT,
            bigMod = ModifierKey.CONTROL,
            rotateLeft = Key.NUM_SEVEN,
            rotateRight = Key.NUM_NINE,
            increase = Key.ADD,
            decrease = Key.SUBTRACT
        }
    },

    nudge = {
        step = {
            smallMod = 0.1,
            normal = 1,
            bigMod = 10,
        },

        keybinds = {
            smallMod = ModifierKey.ALT,
            bigMod = ModifierKey.SHIFT,
            reset = Key.DEL,
            left = Key.LEFT_ARROW,
            right = Key.RIGHT_ARROW,
            forward = Key.UP_ARROW,
            backward = Key.DOWN_ARROW
        }
    },

    rotation = {
        step = {
            smallMod = 0.1,
            normal = 1,
            bigMod = 10,
        },

        keybinds = {
            reset = Key.NUM_TWO,
            smallMod = ModifierKey.ALT,
            bigMod = ModifierKey.CONTROL,
            increase = Key.NUM_THREE,
            decrease = Key.NUM_ONE
        }
    }
}

return config
