from PIL import Image, ImageDraw
import os

BG_COLOR = (250, 247, 242, 255)
BAG_COLOR = (26, 26, 46, 255)
SHIRT_COLOR = (255, 255, 255, 255)

ICON_SIZES_ANDROID = {
    'mipmap-mdpi/ic_launcher.png': 48,
    'mipmap-hdpi/ic_launcher.png': 72,
    'mipmap-xhdpi/ic_launcher.png': 96,
    'mipmap-xxhdpi/ic_launcher.png': 144,
    'mipmap-xxxhdpi/ic_launcher.png': 192,
}

IOS_ICON_SIZES = {
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png': 40,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png': 60,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png': 29,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png': 58,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png': 87,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png': 40,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png': 80,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png': 120,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png': 120,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png': 180,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png': 76,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png': 152,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png': 167,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png': 1024,
}

BASE_SIZE = 1024


def draw_icon(size):
    img = Image.new('RGBA', (size, size), BG_COLOR)
    draw = ImageDraw.Draw(img)

    # background accent circle
    accent_radius = int(size * 0.45)
    draw.ellipse(
        [
            (size - accent_radius) / 2,
            (size - accent_radius) / 2,
            (size + accent_radius) / 2,
            (size + accent_radius) / 2,
        ],
        fill=(245, 236, 227, 255),
    )

    # shirt body
    shirt = [
        (size * 0.28, size * 0.36),
        (size * 0.24, size * 0.52),
        (size * 0.24, size * 0.66),
        (size * 0.34, size * 0.74),
        (size * 0.34, size * 0.58),
        (size * 0.46, size * 0.54),
        (size * 0.46, size * 0.46),
        (size * 0.54, size * 0.46),
        (size * 0.54, size * 0.54),
        (size * 0.66, size * 0.58),
        (size * 0.66, size * 0.74),
        (size * 0.76, size * 0.66),
        (size * 0.76, size * 0.52),
        (size * 0.72, size * 0.36),
        (size * 0.62, size * 0.42),
        (size * 0.56, size * 0.40),
        (size * 0.44, size * 0.40),
        (size * 0.38, size * 0.42),
    ]
    draw.polygon(shirt, fill=BAG_COLOR)

    # collar accent
    collar = [
        (size * 0.42, size * 0.40),
        (size * 0.46, size * 0.30),
        (size * 0.54, size * 0.30),
        (size * 0.58, size * 0.40),
        (size * 0.54, size * 0.44),
        (size * 0.46, size * 0.44),
    ]
    draw.polygon(collar, fill=SHIRT_COLOR)

    # sleeve details
    draw.line((size * 0.24, size * 0.52, size * 0.34, size * 0.54), fill=SHIRT_COLOR, width=int(size * 0.02))
    draw.line((size * 0.76, size * 0.52, size * 0.66, size * 0.54), fill=SHIRT_COLOR, width=int(size * 0.02))

    return img


def save_sizes():
    base = draw_icon(BASE_SIZE)

    for path, icon_size in {**ICON_SIZES_ANDROID, **IOS_ICON_SIZES}.items():
        full_path = os.path.join(os.getcwd(), 'android/app/src/main/res', path) if path.startswith('mipmap') else os.path.join(os.getcwd(), path)
        folder = os.path.dirname(full_path)
        if not os.path.exists(folder):
            os.makedirs(folder, exist_ok=True)
        resized = base.resize((icon_size, icon_size), Image.LANCZOS)
        resized.save(full_path)
        print(f'Saved {full_path}')


if __name__ == '__main__':
    save_sizes()
