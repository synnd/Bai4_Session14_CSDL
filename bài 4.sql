-- Đầu vào : IN
-- Mã bênhj nhận : p_ patient_id
-- Số tiền thanh toán: p_amount 
-- Đầu ra : OUT
-- thông báo : message

-- So sánh 2 chiến lược
-- Chiến lược 1:  bắt lỗi thụ động
-- ưu điểm: code ngắn gọn, tốc độ thực thi nhanh, 
-- Nhược điểm: phụ thuộc vào database với các ràng buộc, khó kiểm tra lỗi
-- Chiến lược 2 :  chủ động bắt lỗi
-- Ưu điểm: quản lí luồng sử lí tốt hơn, chặt chẽ hơn, có thông báo cụ thể dễ hiểu hơn
-- Nhược điêm: code dài hơn

-- ==> Chọn chiến lược 2 vì đây là tiêu chuẩn trong hệ thông ngân hàng
-- dữ liệu liên quan đến tiền bạc cần phải được bảo vệ cẩn thận trước khi giao dịch

-- Luồng xử lí
-- cài đặt bẫy lỗi hệ thống 
-- khai báo các biến lưu số dư hiện tại 
-- kiểm tra số dư hiện tại so với số tiền thanh toán
-- thực hiện update trừ tiền ví, giảm nợ công
-- thông báo

DELIMITER //

CREATE PROCEDURE PayHospitalFee_OneTouch(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_balance DECIMAL(18,2);
	-- Tạo bẫy lỗi hệ thống
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống: Giao dịch thất bại và đã được hoàn tác!';
    END;
	-- check tiền thanh toán
    IF p_amount <= 0 THEN
        SET p_message = 'Lỗi: Số tiền thanh toán không hợp lệ (phải lớn hơn 0)';
    ELSE
        START TRANSACTION;

        SELECT balance INTO v_balance 
        FROM Wallets 
        WHERE patient_id = p_patient_id ;

        -- 5. Đối chiếu logic nghiệp vụ
        IF v_balance < p_amount THEN
            SET p_message = 'Thất bại: Số dư ví không đủ để thực hiện thanh toán';
            ROLLBACK;
        ELSE
            -- Trừ tiền ví, giảm nợ công
            UPDATE Wallets 
            SET balance = balance - p_amount 
            WHERE patient_id = p_patient_id;

            UPDATE Patient_Invoices 
            SET total_due = total_due - p_amount 
            WHERE patient_id = p_patient_id;

            SET p_message = 'Thành công: Đã thanh toán viện phí';
            COMMIT;
        END IF;
    END IF;
END //
DELIMITER ;
-- Hợp lệ (người 1 có 500k)
CALL PayHospitalFee_OneTouch(1,200000,@msg);
SELECT @msg; 
-- Số dư không đủ (người 2 có 50k)
CALL PayHospitalFee_OneTouch(2,100000,@msg);
SELECT @msg; 
-- Nhập số tiền âm => lỗi
CALL PayHospitalFee_OneTouch(1,-200000,@msg);
SELECT @msg; 