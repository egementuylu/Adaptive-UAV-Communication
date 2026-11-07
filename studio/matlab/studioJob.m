function studioJob
% No client-provided code, paths or command text are evaluated.
repo=getenv('STUDIO_REPO');out=getenv('STUDIO_OUT');id=getenv('STUDIO_JOB');
cd(repo);startupProject;addpath(fullfile(repo,'experiments'));addpath(fullfile(repo,'studio','matlab'));
set(groot,'defaultFigureVisible','off');
diary(fullfile(out,'matlab.log'));cleanup=onCleanup(@()diary('off'));
disp(version);
studioMeta=struct('matlabVersion',version,'sourceSHA',getenv('STUDIO_SOURCE_SHA'), ...
 'runnerVersion','studioJob@adapterAndInputSHA256','provenance','ASSUMED', ...
 'job',id,'physicalActuation',false,'controllerPolicy','CP-L1-002 OPEN');
studioFid=fopen(fullfile(out,'metadata.json'),'w');fwrite(studioFid,jsonencode(studioMeta),'char');fclose(studioFid);
try
 switch id
  case 'export'
   studioExport(out,getenv('STUDIO_SOURCE_SHA'),str2double(getenv('STUDIO_MISS')));
  case 'videoFrames'
   studioVideoFrames(out);
  case 'tests'
   suite=matlab.unittest.TestSuite.fromFolder(fullfile(repo,'tests'),'IncludingSubfolders',true);
   r=run(suite);T=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]','VariableNames',{'Name','Passed','Failed','Incomplete','Duration_s'});
   writetable(T,fullfile(out,'test-results.csv'));assertSuccess(r);
  case 'runRefinedConvergence'
   runRefinedConvergence(out);
  otherwise
   allowed={'demo_week04_l0','demo_shared_tracker_l1','demo_cp_l1_002_overhead','demo_cp_l1_002_phases_envelope','demo_cp_l1_002_resolution_sensitivity'};
   assert(any(strcmp(id,allowed)),'studio:Denied','Unknown job');
   runExperiment(id,out,repo);
 end
 close all;
catch err
 fid=fopen(fullfile(out,'error.txt'),'w');fprintf(fid,'%s',getReport(err,'extended','hyperlinks','off'));fclose(fid);rethrow(err);
end
end
function runExperiment(studioExperimentId,studioOutputPath,studioProjectRoot)
% Script workspaces are isolated from runner output path and exception handler.
run(fullfile(studioProjectRoot,'experiments',[studioExperimentId '.m']));
studioVars=whos;
for studioVi=1:numel(studioVars)
 studioVn=studioVars(studioVi).name;
 if strcmp(studioVars(studioVi).class,'table'),writetable(eval(studioVn),fullfile(studioOutputPath,[studioVn '.csv']));end
end
if strcmp(studioExperimentId,'demo_week04_l0')
 studioScalar=struct('telemetry',telemetry,'video',video,'provenance','ASSUMED','videoStatus','RF_MODEL_ONLY_NO_FRAMES');
 studioFid=fopen(fullfile(studioOutputPath,'scalar-results.json'),'w');studioCleanup=onCleanup(@()fclose(studioFid));fwrite(studioFid,jsonencode(studioScalar),'char');
end
studioFigs=findall(groot,'Type','figure');for studioFi=1:numel(studioFigs),exportgraphics(studioFigs(studioFi),fullfile(studioOutputPath,sprintf('plot-%d.png',studioFi)));end
end
