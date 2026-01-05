clear;clc;

addpath(genpath('./'));

Path_LandCover = '../input/';
Path_YrGPPYr = '../output/14_CMIP6TIF_05DEG/';
Path_GPPts = '../output/18_CMIP20yrGPPts/';

system(['rm -rf ',Path_GPPts]);
system(['mkdir -p ',Path_GPPts]);

RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG050DEG_20012010.tif'];  %Landcover坐标
[LandCover,R]= readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);

LandCover = double(LandCover);
% 掩膜 (非陆地区域)
Mask = (LandCover == 0 | LandCover == 17 | LandCover == 13 | LandCover == 15 | LandCover == 16);


% 模型 & 情景 & SPEI 时标
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'}; %,'MPI-ESM1-2-HR'
SSPList  = {'ssp126','ssp245','ssp370','ssp585'};

% 定义 20 年段
% ========================
Periods = [
    1980 2000;   % baseline
    2001 2020;
    2021 2040;
    2041 2060;
    2061 2080;
    2081 2100];

BaseYear = 1980;

for i = 1:numel(ModeList)
    ModeName = ModeList{i};

    HistGPP = [];

    % ======== ① 读取历史 === % YrGPP: 300×720×35
    for yr = 1980 : 2014
        YearName = num2str(yr);

        YrGPP = readgeoraster([Path_YrGPPYr,ModeName,'/','historical/CMIP6.',ModeName,'.AnuGPP.',YearName,'.tif']);
        HistGPP = cat(3,HistGPP,YrGPP);

    end
   
    % 对每个 SSP
    for s = 1:numel(SSPList)

        SSPName = SSPList{s};
     
        % 创建 SSP 文件夹
        OutDir = [Path_GPPts,ModeName,'/'];
        system(['mkdir -p ',OutDir]);

        FutureGPP = [];  
             % --- ② 读取 SSP 的 86 年 ---  % 300×720×86
        for yr = 2015 : 2100
            YearName = num2str(yr);
    
            YrGPP = readgeoraster([Path_YrGPPYr,ModeName,'/',SSPName,'/CMIP6.',ModeName,'.AnuGPP.',YearName,'.tif']);
            FutureGPP = cat(3,FutureGPP,YrGPP);
    
        end
       
        
         % --- ③ 拼接成 1980–2100 共 121 年 ---
        GPPssp = cat(3, HistGPP, FutureGPP);
       
      
        % --- ④ 分割成每 20 年一组 ---
        for p = 1:size(Periods,1)

            yr1 = Periods(p,1);
            yr2 = Periods(p,2);

            % 时间索引
            Idx = (yr1 - BaseYear + 1) : (yr2 - BaseYear + 1);

            % 直接保留 20 年全部原始数据
            GPP20yr = GPPssp(:,:,Idx);   % 300×720×20

            % --- ⑤ 保存每一个 20 年段 ---
            OutFile = [OutDir, ModeName,'_',SSPName,'_',num2str(yr1),'_',num2str(yr2),'_YrGPP.mat'];
            save(OutFile,'GPP20yr');

            
        end
    end
end
