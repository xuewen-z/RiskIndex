clear;clc;

Path_Sen   = '../output/07_Sen17GPP/';
Path_Gama  = '../output/08_Capa17GPP/';
Path_Vul   = '../output/09_Vul17GPP/';

system(['rm -rf ',Path_Vul]);
system(['mkdir -p ',Path_Vul]);

% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};

% === 干旱等级 ===
LevelNames = {'Moderate', 'Severe', 'Extreme'};

for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};

     % === 循环三个干旱等级 ===
    for lv = 1:numel(LevelNames)
        LvName = LevelNames{lv};

    % === 读取 S 与 γ ===
    SenData  = load([Path_Sen,  'Sen_',  SPEIName,LvName,'.mat']);
    CapaData = load([Path_Gama, 'Capa_', SPEIName,LvName,'.mat']);

    SenMap  = SenData.SenMap;
    CapaMap = CapaData.CapaMap;

    % === 计算 V ===
    VMap = SenMap .*(1-CapaMap);
    VMap(~isfinite(VMap)) = nan;
 

    % === 保存结果 ===
    save([Path_Vul,'Vul_',SPEIName,LvName,'.mat'], 'VMap','SenMap','CapaMap','-v7.3');
    
    end
    disp(['Done: ',SPEIName])
end