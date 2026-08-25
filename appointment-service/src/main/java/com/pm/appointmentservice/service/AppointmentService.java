package com.pm.appointmentservice.service;

import com.pm.appointmentservice.dto.AppointmentResponseDto;
import com.pm.appointmentservice.entity.CachedPatient;
import com.pm.appointmentservice.repository.AppointmentRepository;
import com.pm.appointmentservice.repository.CachedPatientRepository;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.stereotype.Service;

@Service
public class AppointmentService {

  private final AppointmentRepository appointmentRepository;
  private final CachedPatientRepository cachedPatientRepository;

  public AppointmentService(AppointmentRepository appointmentRepository,
      CachedPatientRepository cachedPatientRepository) {
    this.appointmentRepository = appointmentRepository;
    this.cachedPatientRepository = cachedPatientRepository;
  }

  public List<AppointmentResponseDto> getAppointmentsByDateRange(
      LocalDateTime from, LocalDateTime to
  ) {
    return appointmentRepository.findByStartTimeBetween(from, to).stream()
        .map(appointment -> {

          String name = cachedPatientRepository
              .findById(appointment.getPatientId())
              .map(CachedPatient::getFullName)
              .orElse("Unknown");

          AppointmentResponseDto appointmentResponseDto
              = new AppointmentResponseDto();

          appointmentResponseDto.setId(appointment.getId());
          appointmentResponseDto.setPatientId(appointment.getPatientId());
          appointmentResponseDto.setStartTime(appointment.getStartTime());
          appointmentResponseDto.setEndTime(appointment.getEndTime());
          appointmentResponseDto.setReason(appointment.getReason());
          appointmentResponseDto.setVersion(appointment.getVersion());
          appointmentResponseDto.setPatientName(name);

          return appointmentResponseDto;
        }).toList();
  }

  public AppointmentResponseDto createAppointment(com.pm.appointmentservice.dto.AppointmentRequestDto request) {
    com.pm.appointmentservice.entity.Appointment appointment = new com.pm.appointmentservice.entity.Appointment(
        request.getPatientId(),
        request.getStartTime(),
        request.getEndTime(),
        request.getReason()
    );
    
    com.pm.appointmentservice.entity.Appointment saved = appointmentRepository.save(appointment);
    
    String name = cachedPatientRepository
        .findById(saved.getPatientId())
        .map(CachedPatient::getFullName)
        .orElse("Unknown");

    AppointmentResponseDto dto = new AppointmentResponseDto();
    dto.setId(saved.getId());
    dto.setPatientId(saved.getPatientId());
    dto.setStartTime(saved.getStartTime());
    dto.setEndTime(saved.getEndTime());
    dto.setReason(saved.getReason());
    dto.setVersion(saved.getVersion());
    dto.setPatientName(name);

    return dto;
  }
}
