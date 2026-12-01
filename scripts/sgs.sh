# Sourced inside the toolchain container (in-sdk.sh), in a work directory
# holding <name>.onnx, input.ini and pre.py:
#   sgs_build <name> <input shape> <input> <outputs> <calibration dir>
# makes <name>.img for $TARGET's IPU, the log in log.txt.
#   s1   SGS_converter.py does it in one: convert, calibrate, compile.
#   i6e  SGS_IPU_SDK v1.2.2 has no SGS_converter.py; the same three steps are
#        its ConvertTool.py, calibrator.py and compiler.py, given the same
#        input.ini, pre.py and calibration pictures.
sgs_build() {
	local name=$1 shape=$2 input=$3 outputs=$4 cal=$5
	case $TARGET in
	s1)
		python3 -W ignore /sdk/Scripts/ConvertTool/SGS_converter.py onnx \
			--model_file "$name.onnx" --input_shapes "$shape" --input_config input.ini \
			--input_arrays "$input" --output_arrays "$outputs" \
			-i "$cal" -n pre.py --output_file "$name.img" > log.txt 2>&1
		;;
	i6e)
		{
			python3 /src/scripts/onnx_i6e.py "$name.onnx" &&
			python3 -W ignore /sdk/Scripts/ConvertTool/ConvertTool.py onnx \
				--model_file "$name.onnx" --input_shapes "$shape" --input_config input.ini \
				--input_arrays "$input" --output_arrays "$outputs" \
				--output_file "${name}_float.sim" &&
			python3 -W ignore /sdk/Scripts/calibrator/calibrator.py -i "$cal" \
				-m "${name}_float.sim" --input_config input.ini -n pre.py \
				--num_process "$(nproc)" -o "${name}_fixed.sim" &&
			python3 -W ignore /sdk/Scripts/calibrator/compiler.py \
				-m "${name}_fixed.sim" -o "$name.img"
		} > log.txt 2>&1
		;;
	esac
}
