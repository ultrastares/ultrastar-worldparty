program OpenCVX64Test;

{$mode delphi}

uses
  opencv_types, opencv_core, opencv_imgproc, opencv_highgui;

var
  Image, Gray, Clone: PIplImage;
begin
  if (SizeOf(Pointer) <> 8) or (SizeOf(IplImage) <> 144) or
     not Assigned(cvCreateImage) or not Assigned(cvCvtColor) or
     not Assigned(cvCreateCameraCapture) then
    Halt(1);

  Image := cvCreateImage(CvSizeV(4, 3), IPL_DEPTH_8U, 3);
  if Image = nil then Halt(2);
  Gray := cvCreateImage(CvSizeV(4, 3), IPL_DEPTH_8U, 1);
  if Gray = nil then Halt(3);

  if (Image^.nSize <> SizeOf(IplImage)) or (Image^.width <> 4) or
     (Image^.height <> 3) or (Image^.depth <> 8) or
     (Image^.nChannels <> 3) or (Image^.widthStep < 12) or
     (Image^.imageData = nil) then Halt(4);

  FillChar(Image^.imageData^, Image^.imageSize, 10);
  cvAddS(Image, CV_RGB(17, 17, 17), Image);
  if PByte(Image^.imageData)^ <> 27 then Halt(5);
  cvCvtColor(Image, Gray, CV_BGR2GRAY);
  if PByte(Gray^.imageData)^ <> 27 then Halt(6);
  Clone := cvCloneImage(Image);
  if (Clone = nil) or (PByte(Clone^.imageData)^ <> 27) then Halt(7);
  cvReleaseImage(@Clone);
  cvReleaseImage(@Gray);
  cvReleaseImage(@Image);
  if (Clone <> nil) or (Gray <> nil) or (Image <> nil) then Halt(8);
  WriteLn('OpenCV x64 image layout, creation, conversion and brightness: OK');
end.
