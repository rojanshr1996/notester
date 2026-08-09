import os
import re

def main():
    lib_dir = '/Users/rojanshrestha/Documents/rojan/personalProjects/notester/lib'
    
    open_named_re = re.compile(r'Utilities\.openNamedActivity\(\s*context\s*,\s*Routes\.([a-zA-Z0-9_]+)\s*\)')
    open_named_args_re = re.compile(r'Utilities\.openNamedActivity\(\s*context\s*,\s*Routes\.([a-zA-Z0-9_]+)\s*,\s*arguments\s*:\s*(.*?)\s*\)')
    remove_named_re = re.compile(r'Utilities\.removeNamedStackActivity\(\s*context\s*,\s*Routes\.([a-zA-Z0-9_]+)\s*\)')
    replace_named_re = re.compile(r'Utilities\.replaceNamedActivity\(\s*context\s*,\s*Routes\.([a-zA-Z0-9_]+)\s*\)')
    close_activity_re = re.compile(r'Utilities\.closeActivity\(\s*context\s*\)')
    push_named_re = re.compile(r'Navigator\.of\(\s*context\s*\)\.pushNamed\(\s*Routes\.([a-zA-Z0-9_]+)\s*\)')
    push_named_args_re = re.compile(r'Navigator\.of\(\s*context\s*\)\.pushNamed\(\s*Routes\.([a-zA-Z0-9_]+)\s*,\s*arguments\s*:\s*(.*?)\s*\)')
    push_named_remove_re = re.compile(r'Navigator\.of\(\s*context\s*\)\.pushNamedAndRemoveUntil\(\s*Routes\.([a-zA-Z0-9_]+)\s*,.*?\)')
    pop_re = re.compile(r'Navigator\.of\(\s*context\s*\)\.pop\((.*?)\)')
    pop_re2 = re.compile(r'Navigator\.pop\(\s*context\s*(?:,\s*(.*?))?\)')
    routes_re = re.compile(r'\bRoutes\.([a-zA-Z0-9_]+)\b')
    
    count = 0
    
    for root, dirs, files in os.walk(lib_dir):
        for file in files:
            if not file.endswith('.dart'): continue
            if 'app_router.dart' in file or 'routes.dart' in file: continue
            
            filepath = os.path.join(root, file)
            with open(filepath, 'r') as f:
                content = f.read()
                
            orig_content = content
            
            content = open_named_args_re.sub(r'context.push(AppRoutes.\1, extra: \2)', content)
            content = open_named_re.sub(r'context.push(AppRoutes.\1)', content)
            content = remove_named_re.sub(r'context.go(AppRoutes.\1)', content)
            content = replace_named_re.sub(r'context.pushReplacement(AppRoutes.\1)', content)
            content = close_activity_re.sub(r'context.pop()', content)
            content = push_named_args_re.sub(r'context.push(AppRoutes.\1, extra: \2)', content)
            content = push_named_re.sub(r'context.push(AppRoutes.\1)', content)
            content = push_named_remove_re.sub(r'context.go(AppRoutes.\1)', content)
            content = pop_re.sub(r'context.pop(\1)', content)
            content = pop_re2.sub(r'context.pop(\1)', content)
            
            if content != orig_content:
                content = routes_re.sub(r'AppRoutes.\1', content)
                if 'import \'package:go_router/go_router.dart\';' not in content:
                    lines = content.split('\n')
                    last_import = -1
                    for i, l in enumerate(lines):
                        if l.startswith('import '):
                            last_import = i
                    if last_import != -1:
                        lines.insert(last_import + 1, 'import \'package:go_router/go_router.dart\';')
                        lines.insert(last_import + 2, 'import \'package:notester/presentation/routes/app_router.dart\';')
                    else:
                        lines.insert(0, 'import \'package:notester/presentation/routes/app_router.dart\';')
                        lines.insert(0, 'import \'package:go_router/go_router.dart\';')
                    content = '\n'.join(lines)
                
                with open(filepath, 'w') as f:
                    f.write(content)
                count += 1
                
    print(f"Modified {count} files")

if __name__ == '__main__':
    main()
