clear; clc; addpath(genpath('./'));

%% ====== 路径 ======
Path_LandCover = '../input/';
Path_Shp       = '../misc/WorldContinents-ZXW/';
Path_Out       = '../input/';   % 输出存到 input 或其他目录

%% ====== 读取参考地理范围（使用 LandCover 示例） ======
[~, R] = readgeoraster([Path_LandCover, ...
    'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif']);

nRow = R.RasterSize(1);
nCol = R.RasterSize(2);

%% ====== 构建经纬度网格（与 300×720 完全一致） ======
[LonGrid,LatGrid] = meshgrid( ...
    linspace(R.LongitudeLimits(1)+R.CellExtentInLongitude/2, ...
             R.LongitudeLimits(2)-R.CellExtentInLongitude/2, nCol), ...
    linspace(R.LatitudeLimits(2)-R.CellExtentInLatitude/2, ...
             R.LatitudeLimits(1)+R.CellExtentInLatitude/2, nRow) );


%% ====== 读取六大洲 Shapefile ======
Shp.NA = shaperead([Path_Shp,'NA.shp'],'UseGeoCoords',true);
Shp.SA = shaperead([Path_Shp,'SA.shp'],'UseGeoCoords',true);
Shp.EU = shaperead([Path_Shp,'Eu.shp'],'UseGeoCoords',true);
Shp.AS = shaperead([Path_Shp,'As.shp'],'UseGeoCoords',true);
Shp.AU = shaperead([Path_Shp,'Au.shp'],'UseGeoCoords',true);
Shp.AF = shaperead([Path_Shp,'Af.shp'],'UseGeoCoords',true);

ContNames = {'NA','SA','EU','AS','AU','AF'};

%% ====== 初始化分类图 ======
ContMap = zeros(nRow,nCol);   % 默认 0 = 海洋

%% ====== 按大陆赋值 ======
for c = 1:numel(ContNames)
    cname = ContNames{c};
    poly = Shp.(cname);

    mask_c = false(nRow,nCol);

    for k = 1:length(poly)
        lon = poly(k).Lon;
        lat = poly(k).Lat;

        mask_k = inpolygon(LonGrid,LatGrid,lon,lat);
        mask_c = mask_c | mask_k;
    end

    ContMap(mask_c) = c;   % 1=NA, 2=SA, 3=EU, ...
end

        OutName = [Path_Out,'GlobalContinent_050DEG.tif'];
        geotiffwrite(OutName,ContMap,R,'TiffTags',struct('Compression',Tiff.Compression.LZW));
