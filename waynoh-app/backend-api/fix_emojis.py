#!/usr/bin/env python3
# -*- coding: utf-8 -*-
import re

file_path = r'C:\Users\Asus\Desktop\وينه\WAYNOH\waynoh-app\backend-api\main.py'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Replace emojis with text
replacements = {
    '🚀': '[START]',
    '✅': '[OK]',
    '⏳': '[LOADING]',
    '⚠️': '[WARN]',
    '💾': '[SAVE]',
    '📁': '[CACHE]',
    '❌': '[ERROR]',
    '🔥': '[FIRE]',
    '🔍': '[SEARCH]',
    '📊': '[STATS]',
    '👍': '[GOOD]',
    '✨': '[STAR]',
    '🎯': '[TARGET]',
    '📸': '[PHOTO]',
    '⚙️': '[CONFIG]',
    '🛑': '[STOP]',
}

for emoji, text in replacements.items():
    content = content.replace(emoji, text)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print('Successfully replaced all emojis!')
