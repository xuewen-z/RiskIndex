clear;clc;
addpath(genpath('./'));

Path_Hazard = '../output/05_Hazard17GPP/';
Path_Expose = '../output/06_Expose17GPP/';
Path_Vul    = '../output/09_Vul17GPP/';
Path_Risk   = '../output/10_Risk17GPP/';

system(['rm -rf ',Path_Risk]);
system(['mkdir -p ',Path_Risk]);

% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};

% === 干旱等级 ===
LevelNames = {'Moderate', 'Severe', 'Extreme'};

for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};
    
     % === 读入 E ===
        Efile = [Path_Expose,'Expose.',SPEIName,'.NoneDrought','.mat'];
        Edata = load(Efile);  % ExposeMap (同维度)
        Emap = Edata.ExposeMap;

     % 初始化综合风险
        RtotalMap = nan(size(Emap));

    % === 循环三个干旱等级 ===
    for lv = 1:numel(LevelNames)
        LvName = LevelNames{lv};
        
        % === 读入 H ===
        Hfile = [Path_Hazard,SPEIName,'.Hazard_',LvName,'.mat'];
        Hdata = load(Hfile);  % Hmap
        Hmap = Hdata.Hmap;

       
        % === 读入 V ===
        Vfile = [Path_Vul,'Vul_',SPEIName,LvName,'.mat']; 
        Vdata = load(Vfile);  % VMap
        Vmap = Vdata.VMap;
                   
       
        % === 计算 Risk ===
        RiskMap = Hmap .* Emap .* Vmap;
        
        % === 屏蔽无效值 ===
        RiskMap(~isfinite(RiskMap)) = nan;
        
        % === 保存 ===
        save([Path_Risk,'Risk_',SPEIName,LvName,'.mat'],'RiskMap');
        
        disp(['Risk done: ',SPEIName,LvName])

        RtotalMap(:,:,lv) = RiskMap;
    end
        RiskTotal = sum(RtotalMap,3,'omitnan');
        
        % 如果某个像元三层全是 NaN，就保持 NaN
        allNaNmask = all(isnan(RtotalMap), 3);
        RiskTotal(allNaNmask) = NaN;
        

     save([Path_Risk,'RiskTotal_',SPEIName,'.mat'],'RiskTotal');
end
