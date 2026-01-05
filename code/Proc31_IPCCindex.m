
clear;clc;
addpath(genpath('./'));

Path_LandCover = '../input/';
Path_Risk   = '../output/10_Risk17GPP/';
Path_IPCCindex   = '../output/31_IPCCindex/';

system(['rm -rf ',Path_IPCCindex]);
system(['mkdir -p ',Path_IPCCindex]);

SPEIList = {'spei12'};

% 读取影像数据及其地理信息
RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];  %Landcover坐标
LandCover= readgeoraster(RefeName);
LandCover = double(LandCover);

% 你不需要的植被类型（城市、裸地、水体等）
InvalidLC = (LandCover==0 | LandCover>=11);   % 或根据你的需求调整

RefeName = [Path_LandCover,'IPCC-WGI-references-regions-CMG050DEG.tif'];  
[IPCCWGI,R] = readgeoraster(RefeName);
IPCCWGI = double(IPCCWGI);
IPCCWGI(301:360,:)=[];

% 仅保留陆地区域编号
ValidRegions = 1:45;
Maskland = ismember(IPCCWGI, ValidRegions);
IPCCWGI(~Maskland) = NaN;


for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};

        Rdata = load([Path_Risk,'RiskTotal_',SPEIName,'.mat']);
        Rmap = Rdata.RiskTotal;


         % 保证尺寸一致
    if ~isequal(size(Rmap), size(IPCCWGI))
        error('Size mismatch between Rmap and IPCCWGI!');
    end
    Rmap(InvalidLC) = NaN;
    ValidLC = ~InvalidLC;
    Rmap(ValidLC & isnan(Rmap)) = 0;


    % === 计算每个区域的平均 Risk ===
    Regions = unique(IPCCWGI(~isnan(IPCCWGI)));
    RiskMean = nan(size(Regions));
    for i = 1:length(Regions)
        idx = IPCCWGI == Regions(i);
        RiskMean(i) = mean(Rmap(idx),'omitnan');
    end


     % === 创建区域平均图 ===
    IPCCRisk = nan(size(Rmap));
    for i = 1:length(Regions)
        IPCCRisk(IPCCWGI == Regions(i)) = RiskMean(i);
    end

     % === 创建编号与均值对照表 ===
    IPCCTable = table(Regions(:), RiskMean(:), ...
        'VariableNames', {'RegionID', 'MeanRisk'});


    save([Path_IPCCindex,SPEIName,'.IPCCRisk.mat'],'-regexp','IPCCRisk','IPCCTable');
        
end