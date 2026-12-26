function build_mhw_cpu(compiler)
%BUILD_MHW_CPU Compile the C++ detector for one to eight threads on this platform.
% build_mhw_cpu uses MATLAB's configured C++ compiler (mex -setup C++).
% build_mhw_cpu('clang') uses Apple Command Line Tools on Intel MATLAB
% for macOS. This also covers R2020a running under Rosetta.
if nargin<1, compiler='mex'; end
compiler = validatestring(compiler,{'mex','clang'});
root = fileparts(mfilename('fullpath'));
source = fullfile(root,'src','mhw_engine_cpu.cpp');
dest = fullfile(root,'private');
target = fullfile(dest,['mhw_engine_cpu.' mexext]);
scratch = tempname;
mkdir(scratch);
cleanup = onCleanup(@()rmdir(scratch,'s'));
built = fullfile(scratch,['mhw_engine_cpu.' mexext]);
switch compiler
    case 'mex'
        mex('-R2018a','-O','-outdir',scratch,source);
    case 'clang'
        assert(ismac && strcmp(mexext,'mexmaci64'), ...
            'The clang recipe targets macOS Intel MATLAB. Use build_mhw_cpu for other platforms.');
        script = fullfile(root,'src','build_maci64.sh');
        [status,message] = system(sprintf('/bin/sh %s %s %s', ...
            quotePath(script),quotePath(matlabroot),quotePath(scratch)));
        assert(status==0,'Apple Clang failed. %s',message);
end
assert(isfile(built),'Compiler did not produce the requested binary.');
clear mhw_engine_cpu
movefile(built,target,'f');
rehash
fprintf('Built %s. Run test_mhw(true) from the testing folder to check both versions.\n',target);
end

function out = quotePath(value)
q = char(39);
out = [q strrep(value,q,[q '"' q '"' q]) q];
end
