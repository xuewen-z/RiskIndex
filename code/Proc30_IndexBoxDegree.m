clear;clc;
addpath(genpath('./'));

Path_LandCover = '../input/';
Path_Hazard = '../output/05_Hazard17GPP/';
Path_Expose = '../output/06_Expose17GPP/';
Path_Sen   = '../output/07_Sen17GPP/';
Path_Capacity = '../output/08_Capa17GPP/';
Path_Vul    = '../output/09_Vul17GPP/';
Path_Risk   = '../output/10_Risk17GPP/';
Path_Boxdata   = '../output/30_IndexBoxDegree/';

system(['rm -rf ',Path_Boxdata]);
system(['mkdir -p ',Path_Boxdata]);

SPEIList = {'spei12'};
LevelNames = {'Moderate', 'Severe', 'Extreme'};

% === 替换植被类型为14种biome ===
RefeName = [Path_LandCover,'WWF_TerrEcosBIome14_CMG050DEG.tif'];  
[LandCover,R] = readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);

% biome编号与名称对应表（可根据WWF定义调整）
VegTypes = 1:14;
VegNames = { ...
    'TrMBF', ...  % Tropical & Subtropical Moist Broadleaf Forests
    'TrDBF', ...  % Tropical & Subtropical Dry Broadleaf Forests
    'TrCF',  ...  % Tropical & Subtropical Coniferous Forests
    'TeBF',  ...  % Temperate Broadleaf & Mixed Forests
    'TeCF',  ...  % Temperate Coniferous Forests
    'BoFT',  ...  % Boreal Forests / Taiga
    'TrG',   ...  % Tropical & Subtropical Grasslands, Savannas, Shrublands
    'TeG',   ...  % Temperate Grasslands, Savannas, Shrublands
    'FlG',   ...  % Flooded Grasslands & Savannas
    'MoG',   ...  % Montane Grasslands & Shrublands
    'Tu',    ...  % Tundra
    'MeF',   ...  % Mediterranean Forests, Woodlands & Scrub
    'DXS',   ...  % Deserts & Xeric Shrublands
    'Ma'     ...  % Mangroves
};

nType = numel(VegTypes);

for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};
    
    for lv = 1:numel(LevelNames)
        LvName = LevelNames{lv};
        
        % === 读入各指标 ===
        Hdata = load([Path_Hazard,SPEIName,'.Hazard_',LvName,'.mat']);  Hmap = Hdata.Hmap;
        Vdata = load([Path_Vul,'Vul_',SPEIName,LvName,'.mat']);         Vmap = Vdata.VMap;
        Edata = load([Path_Expose,'Expose.',SPEIName,'.NoneDrought','.mat']); Emap = Edata.ExposeMap;
        Sdata = load([Path_Sen,'Sen_',SPEIName, LvName,'.mat']);        Senmap = Sdata.SenMap;
        Cdata = load([Path_Capacity,'Capa_', SPEIName, LvName,'.mat']); Capamap = Cdata.CapaMap;
        Rdata = load([Path_Risk,'Risk_',SPEIName,LvName,'.mat']);       Rmap = Rdata.RiskMap;

        [nRow,nCol] = size(Hmap);
        mask_valid = isfinite(Hmap) & isfinite(Emap) & isfinite(Vmap) & isfinite(Rmap);
        
        H = Hmap(mask_valid);
        E = Emap(mask_valid);
        V = Vmap(mask_valid);
        R = Rmap(mask_valid);
        S = Senmap(mask_valid);
        C = Capamap(mask_valid);
        LC = LandCover(mask_valid);

        % === 初始化结果表 ===
        Stats = table('Size',[nType 10], ...
            'VariableTypes',{'double','string','double','double','double','double','double','double','double','double'}, ...
            'VariableNames',{'TypeID','Name','nPix','Mean_H','Mean_E','Mean_V','Mean_R','Mean_S','Mean_C','Var_R'});

        % === 各biome统计 ===
        for i = 1:nType
            id = VegTypes(i);
            idx = LC == id;
            Stats.TypeID(i) = id;
            Stats.Name(i)   = VegNames{i};
            Stats.nPix(i)   = sum(idx);
            Stats.Mean_H(i) = mean(H(idx),'omitnan');
            Stats.Mean_E(i) = mean(E(idx),'omitnan');
            Stats.Mean_V(i) = mean(V(idx),'omitnan');
            Stats.Mean_R(i) = mean(R(idx),'omitnan');
            Stats.Mean_S(i) = mean(S(idx),'omitnan');
            Stats.Mean_C(i) = mean(C(idx),'omitnan');
            Stats.Var_R(i)  = var(R(idx),'omitnan');
        end

        % === 盒须图数据 ===
        BoxLC = [];
        BoxR  = [];
        BoxH = [];
        BoxE = [];
        BoxV = [];
        BoxS = [];
        BoxC = [];

        for i = 1:nType
            id = VegTypes(i);
            idx = LC == id;
            BoxLC = [BoxLC; repmat(VegNames(i), sum(idx), 1)];
            BoxR  = [BoxR; R(idx)];
            BoxH  = [BoxH; H(idx)];
            BoxE  = [BoxE; E(idx)];
            BoxV  = [BoxV; V(idx)];
            BoxS  = [BoxS; S(idx)];
            BoxC  = [BoxC; C(idx)];
        end
        
        save([Path_Boxdata,SPEIName,'.BoxData_',LvName,'.mat'],'-regexp','^Box*');
        disp(['== Finished ',SPEIName,'_',LvName,' ==']);
    end
end
