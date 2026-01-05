#!/bin/bash

InPath="../output/15_CMIP6SPEIts"
OuPath="../output/16_CMIP6SPEI_05DEG"

rm -rf   $OuPath/
mkdir -p $OuPath/

Thread=1

# 遍历第一层文件夹 (比如 CMCC-ESM2-SPEI_3)
for Model in $(ls $InPath); do
  mkdir -p $OuPath/$Model

  for InName in $InPath/$Model/*.tif; do
    InFile=$(basename $InName)
    
    OuFile=$(echo $InFile | sed 's/025DEG/050DEG/g')
    OuFile=$OuPath/$Model/$OuFile
  
    echo "正在处理 $Model / $InFile -> $OuFile"


    gdalwarp "$InName" "$OuFile" \
      -r bilinear \
      -tr 0.5 0.5 \
      -te -180 -60 180 90 \
      -srcnodata nan -dstnodata nan \
      -co COMPRESS=DEFLATE \
      -t_srs "+proj=longlat +ellps=WGS84" &

    (( Thread++ ))
    if (( Thread % 12 == 0 )); then
      wait
    fi
  done
done

wait
echo "全部完成！"

