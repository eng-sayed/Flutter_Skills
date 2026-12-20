# image_cropper >=10 + file_picker <13 cannot resolve under SwiftPM (TOCropViewController).
import re,os
pub=open('pubspec.yaml').read()
m=re.search(r'(?m)^\s+image_cropper:\s*\^(\d+)',pub); f=re.search(r'(?m)^\s+file_picker:\s*\^(\d+)',pub)
if m and f and int(m[1])>=10 and int(f[1])<13:
    pub=re.sub(r'(?m)^(\s+file_picker:)\s*\S+',r'\1 ^13.0.0',pub)
    pub=re.sub(r'(?m)^(\s+share_plus:)\s*\^(\d|1[0-2])\.\S+',r'\1 ^13.0.0',pub)
    open('pubspec.yaml','w').write(pub); print('bumped file_picker/share_plus')
    p='lib/src/core/shared/helpers/image_helper.dart'
    if os.path.exists(p):
        s=open(p).read()
        # multi pick
        s=re.sub(r"final FilePickerResult\? result = await FilePicker\.platform\.pickFiles\(\s*type: FileType\.custom,\s*allowMultiple: true,","final result = await FilePicker.pickFiles(\n      type: FileType.custom,",s)
        s=re.sub(r"if \(result != null && result\.files\.isNotEmpty\) \{\s*final List<File> files = result\.files\s*\.where\(\(file\) => file\.path != null\)\s*\.map\(\(file\) => File\(file\.path!\)\)\s*\.toList\(\);\s*return files;\s*\}\s*return \[\];",
            "return [\n      for (final file in result)\n        if (file.path case final path?) File(path),\n    ];",s)
        # single pick returning File
        s=re.sub(r"if \(result != null && result\.files\.single\.path != null\) \{\s*final String filePath = result\.files\.single\.path!;\s*return File\(filePath\);\s*\}\s*return null;",
            "final path = result?.path;\n    return path == null ? null : File(path);",s)
        s=re.sub(r"(final (?:FilePickerResult\? )?result = await )FilePicker\.platform\.pickFiles\(",r"final result = await FilePicker.pickFile(",s)
        s=s.replace("result?.files.single.path","result?.path").replace("final file = result?.files.single;","final file = result;")
        open(p,'w').write(s); print('migrated picker calls')
