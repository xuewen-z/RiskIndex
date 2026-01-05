clear;clc;
addpath(genpath('./'));

% 输入输出路径
Path_LandCover = '../input/';
Path_YrSPEImon = '../input/CMIP6SPEI/';   % 存放解压后的SPEI月度tif
Path_SPEIts    = '../output/15_CMIP6SPEIts/';

% system(['rm -rf ',Path_SPEIts]);
% system(['mkdir -p ',Path_SPEIts]);

% 参考文件 (只用来获取投影/空间参考)
RefeName = [Path_LandCover,'LCTIGBP_USGS_MCD12Q1_Y10_CMG025DEG_20012010.tif'];  
[LandCover,R]= readgeoraster(RefeName);
Proj = geotiffinfo(RefeName);
LandCover = double(LandCover);

% 掩膜 (非陆地区域)
Mask = (LandCover == 0 | LandCover == 17 | LandCover == 13 | LandCover == 15 | LandCover == 16);

% 模型 & 情景 & SPEI 时标
ModeList = {'CMCC-ESM2','CNRM-ESM2-1','IPSL-CM6A-LR','MPI-ESM1-2-HR'};
SSPList  = {'historical','ssp126','ssp245','ssp370','ssp585'};
SPEIList = {'SPEI_12'};  % 注意这里与解压后的文件夹一致

for i = 5:numel(ModeList) 
    ModeName = ModeList{i};

    for j = 1:numel(SPEIList)
        SPEIName = SPEIList{j};

            InPath = fullfile(Path_YrSPEImon, [ModeName '-' SPEIName], SPEIName);
            Files = dir(fullfile(InPath,'*.tif'));


        for s = 1:numel(SSPList)
            SSPName = SSPList{s};

            SSPFiles = Files(contains({Files.name}, SSPName));
            
            % 提取所有年份
            Years = unique(cellfun(@(x) str2double(x(end-9:end-6)), {SSPFiles.name}));

            MulYrSPEI = [];

            for y = 1:numel(Years)
                Year = Years(y);
                YearFiles = Files(contains({Files.name}, num2str(Year)));

                MonStack = [];
                for f = 1:numel(YearFiles)
                    MonFile = fullfile(InPath,YearFiles(f).name);
                    MonSPEI = readgeoraster(MonFile);
                    MonSPEI = double(MonSPEI);

                    % 应用掩膜
                    MonSPEI(Mask) = nan;

                    MonStack = cat(3,MonStack,MonSPEI);
                end

                YrSPEI = mean(MonStack,3,'omitnan');
                MulYrSPEI = cat(3,MulYrSPEI,YrSPEI);  % 1980-2014   2015-2100
            end

         
            FilePath = fullfile(Path_SPEIts,ModeName);
            system(['mkdir -p ',FilePath]);
               
            OutName = fullfile(FilePath,[ModeName,'_',SPEIName,'_',SSPName,'.MulYrSPEI_025DEG.tif']);
            geotiffwrite(OutName,MulYrSPEI,R,'TiffTags',struct('Compression',Tiff.Compression.LZW));
        
            disp(['Done with ',ModeName,' - ',SPEIName,' - ',SSPName])
        end
    end
end
