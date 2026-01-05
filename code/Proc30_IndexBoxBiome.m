clear;clc;
addpath(genpath('./'));

Path_LandCover = '../input/';
Path_Risk   = '../output/10_Risk17GPP/';
Path_Boxdata   = '../output/30_IndexBoxBiome/';

system(['rm -rf ',Path_Boxdata]);
system(['mkdir -p ',Path_Boxdata]);

SPEIList = {'spei12'};

% === 植被类型为14种biome ===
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
           
        % === 读入指标 ===
        Rdata = load([Path_Risk,'RiskTotal_',SPEIName,'.mat']);
        Rmap = Rdata.RiskTotal;

            mask_valid = isfinite(Rmap) & isfinite(LandCover);
            R = Rmap(mask_valid);
            LC = LandCover(mask_valid);

        % === 初始化 Box 数据 ===
        BoxLC = [];
        BoxR  = [];

        for i = 1:nType
            id = VegTypes(i);
            idx = LC == id;
            if sum(idx) > 0
                BoxLC = [BoxLC; repmat(VegNames(i), sum(idx), 1)];
                BoxR  = [BoxR; R(idx)];
            end
        end

       
        save([Path_Boxdata,SPEIName,'.BoxData_RiskTotal.mat'],'-regexp','^Box*');
        disp(['== Finished ',SPEIName,' ==']);
end

