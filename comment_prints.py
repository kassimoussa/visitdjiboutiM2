import os
import re


def comment_out_prints(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    result = []
    i = 0
    modified = False

    while i < len(lines):
        line = lines[i]
        stripped = line.lstrip()

        # Skip already-commented lines
        if stripped.startswith('//'):
            result.append(line)
            i += 1
            continue

        # Check if this line has a standalone print( statement
        match = re.match(r'^(\s*)print\(', line)
        if match:
            # Count parentheses to find the end of the print statement
            paren_depth = 0
            statement_lines = []
            j = i
            found_end = False

            while j < len(lines):
                current_line = lines[j]
                in_single_quote = False
                in_double_quote = False
                escape_next = False

                for ch in current_line:
                    if escape_next:
                        escape_next = False
                        continue
                    if ch == chr(92):  # backslash
                        escape_next = True
                        continue
                    if ch == chr(39) and not in_double_quote:  # single quote
                        in_single_quote = not in_single_quote
                    elif ch == chr(34) and not in_single_quote:  # double quote
                        in_double_quote = not in_double_quote
                    elif not in_single_quote and not in_double_quote:
                        if ch == '(':
                            paren_depth += 1
                        elif ch == ')':
                            paren_depth -= 1
                            if paren_depth == 0:
                                found_end = True

                statement_lines.append(current_line)
                j += 1

                if found_end:
                    break

            if found_end:
                for sl in statement_lines:
                    line_indent = len(sl) - len(sl.lstrip())
                    line_indent_str = sl[:line_indent]
                    line_content = sl[line_indent:]
                    result.append(line_indent_str + '// ' + line_content)
                modified = True
                i = j
            else:
                result.append(line)
                i += 1
        else:
            result.append(line)
            i += 1

    if modified:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.writelines(result)
        return True
    return False


def main():
    lib_dir = r'd:\devlutter_projectsisitdjiboutivcc\lib'
    total_files = 0
    modified_files = 0

    for root, dirs, files in os.walk(lib_dir):
        for fname in files:
            if fname.endswith('.dart'):
                fpath = os.path.join(root, fname)
                total_files += 1
                if comment_out_prints(fpath):
                    modified_files += 1
                    print(f'Modified: {fpath}')

    print(f'Scanned {total_files} files, modified {modified_files} files.')


if __name__ == '__main__':
    main()
