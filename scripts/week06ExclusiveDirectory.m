function week06ExclusiveDirectory(outDir)
% Atomic creation: refuse an existing directory, including concurrent creation.
    try
        java.nio.file.Files.createDirectory(java.nio.file.Paths.get(outDir,javaArray('java.lang.String',0)), ...
            javaArray('java.nio.file.attribute.FileAttribute',0));
    catch cause
        error('week06:ExclusiveOutput','Cannot exclusively create output: %s',cause.message);
    end
end
