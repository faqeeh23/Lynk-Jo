import os
from PIL import Image, ImageDraw, ImageFont

def create_circle_icon(filename, color, size=(120, 120)):
    # Create transparent image
    img = Image.new('RGBA', size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    # Draw a thick circle (ring)
    # Bonding box for circle
    padding = 10
    bbox = (padding, padding, size[0] - padding, size[1] - padding)
    
    # Draw stroke
    draw.ellipse(bbox, outline=color, width=15)
    
    img.save(filename)
    print(f"Created {filename}")

def create_text_icon(filename, text, color, size=(150, 60)):
    img = Image.new('RGBA', size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    # Try to load a font, fallback to default
    try:
        # Try a common windows font like Arial or Segoe UI
        font = ImageFont.truetype("arial.ttf", 40)
    except IOError:
        font = ImageFont.load_default()
    
    # Calculate text position (center)
    # simplistic centering
    draw.text((10, 5), text, font=font, fill=color)
    
    img.save(filename)
    print(f"Created {filename}")

def main():
    # Colors from AppColors
    # primary700 = Color(0xFF2E4A73) -> (46, 74, 115)
    primary700 = (46, 74, 115, 255)
    # primary300 = Color(0xFF8FB3DD) -> (143, 179, 221)
    primary300 = (143, 179, 221, 255)
    
    base_dir = r"c:\Users\moham\OneDrive\Documents\GitHub\WASLAH\waynoh-app\flutter_app\assets\images"
    
    # Ensure directory exists
    if not os.path.exists(base_dir):
        os.makedirs(base_dir)
        
    create_circle_icon(os.path.join(base_dir, "link_dark.png"), primary700)
    create_circle_icon(os.path.join(base_dir, "link_light.png"), primary300)
    create_text_icon(os.path.join(base_dir, "lynk_text.png"), "Lynk", primary700)

if __name__ == "__main__":
    main()
