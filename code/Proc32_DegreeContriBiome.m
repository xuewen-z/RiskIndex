clear;clc;
addpath(genpath('./'));

Path_LandCover = '../input/';
Path_Hazard = '../output/05_Hazard17GPP/';
Path_Expose = '../output/06_Expose17GPP/';
Path_Sen   = '../output/07_Sen17GPP/';
Path_Capacity = '../output/08_Capa17GPP/';
Path_Vul    = '../output/09_Vul17GPP/';
Path_Risk   = '../output/10_Risk17GPP/';
Path_Boxdata   = '../output/32_DegreeContriBiome/';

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
    
        
        % === 读入各指标 ===
        MD = load([Path_Risk,'Risk_',SPEIName,LevelNames{1},'.mat']);
        SD = load([Path_Risk,'Risk_',SPEIName,LevelNames{2},'.mat']);
        ED = load([Path_Risk,'Risk_',SPEIName,LevelNames{3},'.mat']);

        RMD = MD.RiskMap;
        RSD = SD.RiskMap;
        RED = ED.RiskMap;

                % === 统计每个生态群落下不同风险等级的占比 ===
        PctMD = nan(nType,1);
        PctSD = nan(nType,1);
        PctED = nan(nType,1);

        for i = 1:nType
            mask = (LandCover == VegTypes(i));


            % 各风险等级的累计风险值
            SumMD = nansum(RMD(mask));
            SumSD = nansum(RSD(mask));
            SumED = nansum(RED(mask));
        
            TotalRisk = SumMD + SumSD + SumED;

            % 转换为百分比
            PctMD(i) = SumMD / TotalRisk * 100;
            PctSD(i) = SumSD / TotalRisk * 100;
            PctED(i) = SumED / TotalRisk * 100;
        end

        % === 合并结果矩阵 ===
        PctMatrix = [PctMD, PctSD, PctED];

        % === 保存统计数据 ===
        save([Path_Boxdata, 'BiomeRiskPct_', SPEIName, '.mat'], 'PctMatrix', 'VegNames');
end


