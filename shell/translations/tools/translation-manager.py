#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Translation File Management Script
Used to update and extract translatable texts, manage JSON translation file key comparison
"""

import os
import json
import re
import sys
import argparse
from pathlib import Path
from typing import Dict, Set, List, Tuple
import tempfile
import subprocess

class TranslationManager:
    def __init__(self, translations_dir: str, source_dir: str, yes_mode: bool = False):
        self.translations_dir = Path(translations_dir)
        self.source_dir = Path(source_dir)
        self.temp_extracted_file = None
        self.yes_mode = yes_mode
        
        # Ensure translation directory exists
        self.translations_dir.mkdir(parents=True, exist_ok=True)
        
    # Folders that never hold shell code (translations themselves, VCS data, docs, test worktrees)
    SKIP_DIRS = {".git", "translations", "docs", "worktrees", "node_modules", "__pycache__"}
    ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "b": "\b", "f": "\f", "v": "\v", "0": "\0"}

    @classmethod
    def _parse_literal(cls, text: str, pos: int):
        """Parse the JS string literal starting at text[pos]. Returns (value, end) or None.

        Handles ", ' and ` quotes with escapes (\\n, \\", \\uXXXX ...). A template literal that
        interpolates (${...}) is not a constant key, so it is rejected."""
        quote = text[pos]
        out = []
        i = pos + 1
        while i < len(text):
            c = text[i]
            if c == quote:
                return "".join(out), i + 1
            if c == "\\":
                i += 1
                if i >= len(text):
                    return None
                e = text[i]
                if e in cls.ESCAPES:
                    out.append(cls.ESCAPES[e])
                elif e == "u" and text[i + 1:i + 5].isalnum() and len(text[i + 1:i + 5]) == 4:
                    out.append(chr(int(text[i + 1:i + 5], 16)))
                    i += 4
                elif e == "x" and len(text[i + 1:i + 3]) == 2:
                    out.append(chr(int(text[i + 1:i + 3], 16)))
                    i += 2
                elif e == "\n":
                    pass  # line continuation
                else:
                    out.append(e)  # \" \' \` \\ and unknown escapes
            elif quote == "`" and c == "$" and text[i + 1:i + 2] == "{":
                return None
            elif c == "\n" and quote != "`":
                return None
            else:
                out.append(c)
            i += 1
        return None

    def extract_translatable_texts(self) -> Set[str]:
        """Extract the keys of every Translation.tr("...") call in *.qml and *.js files."""
        return set(self.extract_with_sources().keys())

    def extract_with_sources(self) -> Dict[str, str]:
        """Map every key found in Translation.tr("...") to the first file (relative path) using it.

        Keys are taken exactly as the runtime sees them: no trimming, escapes decoded. Calls whose
        argument is not a single literal (concatenations, variables) are reported and skipped."""
        found: Dict[str, str] = {}
        self.skipped_calls: List[str] = []
        call = re.compile(r'(?<![\w])Translation\.tr\(\s*')
        files = []
        for dirpath, dirnames, filenames in os.walk(self.source_dir):
            dirnames[:] = sorted(d for d in dirnames if d not in self.SKIP_DIRS)
            for name in sorted(filenames):
                if name.endswith((".qml", ".js")):
                    files.append(Path(dirpath) / name)
        for file_path in files:
            try:
                content = file_path.read_text(encoding="utf-8")
            except (UnicodeDecodeError, IOError) as e:
                print(f"Warning: Cannot read file {file_path}: {e}")
                continue
            rel = str(file_path.relative_to(self.source_dir))
            for m in call.finditer(content):
                line_start = content.rfind("\n", 0, m.start()) + 1
                if content[line_start:m.start()].lstrip().startswith(("//", "*", "/*")):
                    continue  # commented out
                pos = m.end()
                line_no = content.count("\n", 0, m.start()) + 1
                if pos >= len(content) or content[pos] not in "\"'`":
                    self.skipped_calls.append(f"{rel}:{line_no}: not a literal")
                    continue
                parsed = self._parse_literal(content, pos)
                if parsed is None:
                    self.skipped_calls.append(f"{rel}:{line_no}: unparsable or interpolated literal")
                    continue
                value, end = parsed
                rest = content[end:end + 40].lstrip()
                if not rest.startswith(")"):
                    self.skipped_calls.append(f"{rel}:{line_no}: literal is part of a larger expression")
                    continue
                if value:
                    found.setdefault(value, rel)
        return found

    def create_temp_translation_file(self, texts: Set[str]) -> str:
        """Create temporary JSON file containing extracted texts"""
        temp_data = {}
        for text in sorted(texts):
            temp_data[text] = text  # Key and value are the same, indicating untranslated
            
        # Create temporary file
        with tempfile.NamedTemporaryFile(mode='w', suffix='.json', delete=False, encoding='utf-8') as f:
            json.dump(temp_data, f, ensure_ascii=False, indent=2)
            self.temp_extracted_file = f.name
            
        return self.temp_extracted_file
    
    def load_translation_file(self, lang_code: str) -> Dict[str, str]:
        """Load translation file for specified language"""
        file_path = self.translations_dir / f"{lang_code}.json"
        if file_path.exists():
            try:
                with open(file_path, 'r', encoding='utf-8') as f:
                    return json.load(f)
            except (json.JSONDecodeError, IOError) as e:
                print(f"Warning: Cannot load translation file {file_path}: {e}")
                return {}
        return {}
    
    def save_translation_file(self, lang_code: str, translations: Dict[str, str]):
        """Save translation file"""
        file_path = self.translations_dir / f"{lang_code}.json"
        try:
            with open(file_path, 'w', encoding='utf-8') as f:
                json.dump(translations, f, ensure_ascii=False, indent=2, sort_keys=True)
                f.write("\n")
            print(f"Translation file saved: {file_path}")
        except IOError as e:
            print(f"Error: Cannot save translation file {file_path}: {e}")
    
    def get_available_languages(self) -> List[str]:
        """Get list of available languages"""
        languages = []
        for file_path in self.translations_dir.glob("*.json"):
            lang_code = file_path.stem
            languages.append(lang_code)
        return sorted(languages)
    
    def compare_translations(self, extracted_texts: Set[str], target_lang: str) -> Tuple[Set[str], Set[str]]:
        """Compare extracted texts with existing translation file"""
        existing_translations = self.load_translation_file(target_lang)
        existing_keys = set(existing_translations.keys())
        
        missing_keys = extracted_texts - existing_keys  # Missing keys
        extra_keys = existing_keys - extracted_texts    # Extra keys
        
        return missing_keys, extra_keys
    
    def interactive_update(self, lang_code: str, missing_keys: Set[str], extra_keys: Set[str]):
        """Interactively update translation file, create backup only if updating"""
        translations = self.load_translation_file(lang_code)
        modified = False
        backup_created = False

        # Handle missing keys
        if missing_keys:
            print(f"\nFound {len(missing_keys)} missing translation keys:")
            for i, key in enumerate(sorted(missing_keys), 1):
                print(f"{i}. \"{key}\"")

            if self.ask_yes_no(f"\nAdd these {len(missing_keys)} missing keys?"):
                if not backup_created:
                    backup_file = self.translations_dir / f"{lang_code}.json.bak"
                    with open(backup_file, 'w', encoding='utf-8') as f:
                        json.dump(translations, f, ensure_ascii=False, indent=2)
                    print(f"Created backup: {backup_file}")
                    backup_created = True
                for key in missing_keys:
                    translations[key] = key  # Default value is the key itself
                    modified = True
                print(f"Added {len(missing_keys)} keys")

        # Handle extra keys
        if extra_keys:
            # Only show extra keys that are not marked with /*keep*/
            filtered_extra_keys = [key for key in extra_keys if not (isinstance(translations.get(key, ""), str) and translations.get(key, "").strip().endswith('/*keep*/'))]
            if filtered_extra_keys:
                print(f"\nFound {len(filtered_extra_keys)} extra translation keys:")
                for i, key in enumerate(sorted(filtered_extra_keys), 1):
                    print(f"{i}. \"{key}\" -> \"{translations.get(key, '')}\"")
                if self.ask_yes_no(f"\nDelete these {len(filtered_extra_keys)} extra keys?"):
                    if not backup_created:
                        backup_file = self.translations_dir / f"{lang_code}.json.bak"
                        with open(backup_file, 'w', encoding='utf-8') as f:
                            json.dump(translations, f, ensure_ascii=False, indent=2)
                        print(f"Created backup: {backup_file}")
                        backup_created = True
                    deleted_count = 0
                    for key in filtered_extra_keys:
                        if key in translations:
                            del translations[key]
                            modified = True
                            deleted_count += 1
                    print(f"Deleted {deleted_count} keys")

        # Save changes
        if modified:
            self.save_translation_file(lang_code, translations)
        else:
            print("No changes made")
    
    def ask_yes_no(self, question: str) -> bool:
        """Ask user for confirmation, auto-confirm if yes_mode is True"""
        if getattr(self, "yes_mode", False):
            print(f"{question} (auto-confirmed by --yes)")
            return True
        while True:
            response = input(f"{question} (y/n): ").lower().strip()
            if response in ['y', 'yes']:
                return True
            elif response in ['n', 'no']:
                return False
            else:
                print("Please enter y/yes or n/no")
    
    def cleanup(self):
        """Clean up temporary files"""
        if self.temp_extracted_file and os.path.exists(self.temp_extracted_file):
            os.unlink(self.temp_extracted_file)

def main():
    parser = argparse.ArgumentParser(description="Translation file management tool")
    parser.add_argument("--translations-dir", "-t", 
                       default=str(Path(__file__).resolve().parent.parent),
                       help="Translation files directory (default: the translations folder next to this tool)")
    parser.add_argument("--source-dir", "-s", 
                       default=str(Path(__file__).resolve().parent.parent.parent),
                       help="Source code directory (default: the shell root, the parent of translations/)")
    parser.add_argument("--language", "-l", 
                       help="Specify language code to process (e.g., zh_CN)")
    parser.add_argument("--extract-only", "-e", action="store_true",
                       help="Only extract translatable texts to temporary file")
    parser.add_argument("--show-temp", action="store_true",
                       help="Show temporary extracted file content")
    parser.add_argument("--export-keys", metavar="FILE",
                       help="Write the extracted keys as a sorted JSON array to FILE")
    parser.add_argument("--export-context", metavar="FILE",
                       help="Write a JSON map key -> first file that uses it (relative to the source dir) to FILE")
    parser.add_argument("-y", "--yes", action="store_true",
                       help="Skip all confirmation prompts (auto-confirm)")
    
    args = parser.parse_args()
    
    # Convert to absolute paths
    translations_dir = os.path.abspath(args.translations_dir)
    source_dir = os.path.abspath(args.source_dir)
    
    print(f"Translation directory: {translations_dir}")
    print(f"Source code directory: {source_dir}")
    
    # Check if directories exist
    if not os.path.exists(source_dir):
        print(f"Error: Source code directory does not exist: {source_dir}")
        sys.exit(1)
    
    # Create manager
    manager = TranslationManager(translations_dir, source_dir, yes_mode=args.yes)
    
    try:
        # Extract translatable texts
        print("\nExtracting translatable texts...")
        sources = manager.extract_with_sources()
        extracted_texts = set(sources.keys())
        print(f"Extracted {len(extracted_texts)} translatable texts")
        for note in manager.skipped_calls:
            print(f"Skipped (not a constant key): {note}")
        if args.export_keys:
            with open(args.export_keys, "w", encoding="utf-8") as f:
                json.dump(sorted(extracted_texts), f, ensure_ascii=False, indent=2)
                f.write("\n")
        if args.export_context:
            with open(args.export_context, "w", encoding="utf-8") as f:
                json.dump({k: sources[k] for k in sorted(sources)}, f, ensure_ascii=False, indent=2)
                f.write("\n")
        
        # Create temporary file
        temp_file = manager.create_temp_translation_file(extracted_texts)
        print(f"Created temporary file: {temp_file}")
        
        if args.show_temp:
            print("\nTemporary file contents:")
            with open(temp_file, 'r', encoding='utf-8') as f:
                print(f.read())
        
        if args.extract_only:
            print("Extract-only mode, program finished")
            return
        
        # Get available languages
        available_languages = manager.get_available_languages()
        
        if args.language:
            target_languages = [args.language]
        else:
            print(f"\nAvailable languages: {', '.join(available_languages) if available_languages else 'None'}")
            if not available_languages:
                if manager.yes_mode:
                    print("No existing translation files found, auto-skipping language creation due to --yes")
                    return
                lang_input = input("Enter language code to create (e.g.: zh_CN): ").strip()
                if lang_input:
                    target_languages = [lang_input]
                else:
                    print("No language specified, program finished")
                    return
            else:
                print("Choose language to process:")
                for i, lang in enumerate(available_languages, 1):
                    print(f"{i}. {lang}")
                print("a. Process all languages")
                if manager.yes_mode:
                    choice = 'a'
                    print("Auto-selecting all languages due to --yes")
                else:
                    choice = input("Please choose (enter number, language code, or 'a'): ").strip()
                
                if choice.lower() == 'a':
                    target_languages = available_languages
                elif choice.isdigit() and 1 <= int(choice) <= len(available_languages):
                    target_languages = [available_languages[int(choice) - 1]]
                elif choice in available_languages:
                    target_languages = [choice]
                else:
                    print("Invalid choice, program finished")
                    return
        
        # Process each language
        for lang in target_languages:
            print(f"\n{'='*50}")
            print(f"Processing language: {lang}")
            print('='*50)
            
            missing_keys, extra_keys = manager.compare_translations(extracted_texts, lang)
            
            if not missing_keys and not extra_keys:
                print(f"Translation file for language {lang} is already up to date")
                continue
            
            print(f"Analysis results:")
            print(f"  Missing keys: {len(missing_keys)}")
            # Load translation file for current lang to get values
            current_translations = manager.load_translation_file(lang)
            filtered_extra_keys = [key for key in extra_keys if not (isinstance(current_translations.get(key, ""), str) and current_translations.get(key, "").strip().endswith('/*keep*/'))]
            ignored_extra_keys = [key for key in extra_keys if (isinstance(current_translations.get(key, ""), str) and current_translations.get(key, "").strip().endswith('/*keep*/'))]
            print(f"  Extra keys: {len(filtered_extra_keys)}")
            if ignored_extra_keys:
                print(f"  Ignored keys: {len(ignored_extra_keys)} (marked with /*keep*/)")
            
            if missing_keys or extra_keys:
                manager.interactive_update(lang, missing_keys, extra_keys)
        
    finally:
        # Clean up temporary files
        manager.cleanup()

if __name__ == "__main__":
    main()
