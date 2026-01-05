clear;clc;
addpath(genpath('./'));

%% === 动态适应能力 (C) 计算 ===
Path_LandCover = '../input/';
Path_AnuGPP = '../output/02_Mul17AnuGPP/';
Path_SPEIts = '../output/04_MulSPEIts/';
Path_Capacity = '../output/08_Capa17GPP/';

system(['rm -rf ',Path_Capacity]);
system(['mkdir -p ',Path_Capacity]);

RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];  
[LandCover,R]= readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);

% === 读取逐年 GPP 数据 ===
load([Path_AnuGPP,'AnuGPP.A2001A2022.mat']);  
[nRow,nCol,nYear] = size(MulYrGPP);
Num = nRow * nCol;
% === reshape GPP 为 (Year × Pixel) ===
GPPts = reshape(MulYrGPP, Num, nYear)';   % 22×N

% === 干旱等级定义 ===
LevelList  = {[-1.5, -1], [-2, -1.5], [-inf, -2]};  
LevelNames = {'Moderate','Severe','Extreme'};
% SPEIList = {'spei03','spei06','spei12'};
SPEIList = {'spei12'};

%% === 主循环：逐个 SPEI 时标计算 ===
for s = 1:numel(SPEIList)
    SPEIName = SPEIList{s};

    % === 读入 SPEI ===
    Tmp = load([Path_SPEIts, SPEIName, '.MulYrSPEI.mat']);  
    SPEIts = reshape(Tmp.MulYrSPEI, Num, nYear)';   % 22×N

for lv = 1:numel(LevelList)
    Range = LevelList{lv};
    LvName = LevelNames{lv};

    % === 初始化输出矩阵 ===
    Cavg   = nan(1, Num);        % 平均 C 值
    OmegaAvg = nan(1, Num);      % 平均抵抗力 Ω
    DeltaAvg = nan(1, Num);      % 平均恢复力 Δ
    Cyr    = nan(Num, nYear);    % 每干旱年的 C
    EventCnt = nan(1, Num);       % 干旱事件数

    % === 主循环：逐像元计算 ===
    for i = 1 : Num  %70440
        y = GPPts(:, i);   % GPP (22×1)
        x = SPEIts(:, i);  % SPEI (22×1)

        if all(isnan(y)) || all(isnan(x))
            continue;
        end

        % === 1. 非干旱基准 GPP ===
        % 基线定义：正常气候条件（-1 ≤ SPEI ≤ 1）
        BaseMask = (x >= -1) & (x <= 1) & ~isnan(y);
        if sum(BaseMask) == 0, continue; end
        GPPbase = mean(y(BaseMask), 'omitnan');

        % === 2. 当前干旱等级年份掩膜 ===
        DroughtMask = (x <= Range(2) & x > Range(1)) & ~isnan(y);
        if sum(DroughtMask) == 0, continue; end

        count = 0;
        Clist = nan(sum(DroughtMask), 1);
        OmegaList = nan(sum(DroughtMask), 1);
        DeltaList = nan(sum(DroughtMask), 1);

        % === 3. 循环计算 Ω, Δ, C ===
        for yr = 1:(nYear - 1)
            if DroughtMask(yr) && ~isnan(y(yr+1))
                Ye = y(yr);     % 干旱年
                Ye1 = y(yr+1);  % 干旱后一年


                % === 计算抵抗力 Ω ===
                if Ye > GPPbase
                    Omega = Inf;
                else
                    Omega = GPPbase / abs(Ye - GPPbase);
               
                end

                

                % === 计算 Δ ===
                % 若干旱后一年 Ye1 高于基线 GPPbase，定义 Δ 为正无穷
                if Ye1 > GPPbase
                    delta = Inf;
                else
                delta = abs(Ye - GPPbase) / abs(Ye1 - GPPbase);
                end

                % 下限限制 若 Δ < 1，表示未恢复，按定义令 Δ = 1
                
                    if delta < 1
                    delta = 1;
                    end

                % === 计算 C ===
                Cs = 1 - 1 / Omega;
                Cl = 1 - 1 / delta;
                    
                Ct = Cs.* Cl; 

                if isfinite(Ct)
                    count = count + 1;
                    Clist(count) = Ct;
                    OmegaList(count) = Omega;
                    DeltaList(count) = delta;

                    Cyr(i, yr) = Ct;
                end
            end
        end

        % === 平均适应能力 ===
        if count > 0
            Cavg(i) = mean(Clist(1:count), 'omitnan');
            OmegaAvg(i) = mean(OmegaList(1:count), 'omitnan');
            DeltaAvg(i) = mean(DeltaList(1:count), 'omitnan');
            EventCnt(i) = count;
        end
    end

    % === 还原空间矩阵 ===
    CapaMap = reshape(Cavg, nRow, nCol);
    OmegaMap = reshape(OmegaAvg, nRow, nCol);
    DeltaMap = reshape(DeltaAvg, nRow, nCol);
    
    % 剔除非自然植被
    CapaMap(LandCover >= 11 & LandCover <= 17) = nan;
    OmegaMap(LandCover >= 11 & LandCover <= 17) = nan;
    DeltaMap(LandCover >= 11 & LandCover <= 17) = nan;

    % === 保存结果 ===
    save([Path_Capacity, 'Capa_', SPEIName, LvName,'.mat'], ...
        'CapaMap', 'Cyr', 'EventCnt', '-v7.3');



    FileName=[Path_Capacity,'OmegaMap.',SPEIName, LvName,'.CMG050DEG.tif'];
             geotiffwrite(FileName,OmegaMap,R,'GeoKeyDirectoryTag',...
             Proj.GeoTIFFTags.GeoKeyDirectoryTag,'TiffTags',struct('Compression',Tiff.Compression.LZW));

    FileName=[Path_Capacity,'DeltaMap.',SPEIName, LvName,'.CMG050DEG.tif'];
             geotiffwrite(FileName,OmegaMap,R,'GeoKeyDirectoryTag',...
             Proj.GeoTIFFTags.GeoKeyDirectoryTag,'TiffTags',struct('Compression',Tiff.Compression.LZW));


    disp(['Done: ', SPEIName, ' Capacity map generated.']);
end

end