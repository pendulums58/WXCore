-- WX26-P1-010 ファントム・オブ・ネームレス
-- 以下の２つから１つを選ぶ。
-- ①このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。
-- ②対戦相手のシグニ１体を対象とし、あなたのシグニ１体を場からトラッシュに置いてもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。このターン、あなたは自分の効果によってシグニを場に出せない。
-- 《リコレクトアイコン》［４枚以上］その後、追加であなたのトラッシュからカード１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==1 then Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      -- [の間] 次にダメージを受ける場合、代わりにデッキの上から3枚トラッシュ（強制・1回 FAQ 2）
      local e0=Effect.CreateEffect(e:GetHandler())
      e0:SetType(EFFECT_TYPE_FIELD)
      e0:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
      e0:SetTargetRange(1,0)
      e0:SetLabel(3)
      e0:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e0,tp)
    else
      local tc=Duel.GetFirstTarget()
      local my=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,nil)
      if my:GetCount()>0 and Duel.SelectYesNo(tp) then
        local sac=Duel.SelectCards(tp,my,1,1):GetFirst()
        if sac and Duel.SendToTrash(sac,REASON_EFFECT) and tc and tc:IsLocation(LOCATION_SZONE) then
          aux.AddPower(e,tc,-12000)
        end
      end
      -- [の間] このターン、あなたは自分の効果によってシグニを場に出せない
      local np=Effect.CreateEffect(e:GetHandler())
      np:SetType(EFFECT_TYPE_FIELD)
      np:SetCode(EFFECT_CANNOT_PLAY)
      np:SetTargetRange(LOCATION_HAND+LOCATION_TRASH+LOCATION_ENA+LOCATION_MDECK+LOCATION_UNDER,0)
      np:SetTarget(function(e2,x)
        if not x:IsSigni() then return false end
        local rc=Duel.GetReasonCard()
        return rc~=nil and rc:GetControler()==e2:GetOwnerPlayer()
      end)
      np:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(np,tp)
    end
    if Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=4 then
      local tc=Duel.SelectTarget(tp,nil,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
